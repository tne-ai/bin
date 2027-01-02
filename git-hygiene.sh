#!/usr/bin/env bash
## git-hygiene.sh -- keep the whole repo tree clean: submodules, hooks, dirty, pre-commit, dependabot, baseline, pointers, branches
##
## usage: git-hygiene.sh [-h] [-d] [-v] [-n] [-f] [-C umbrella] [step...]
##   -h  print this help
##   -d  debug (set -x)
##   -v  verbose (pointers: list every commit)
##   -n  dry run: report only (this is the DEFAULT)
##   -f  apply: open PRs, queue merges, install missing git hooks
##   -C  umbrella repo (default: the repo containing the current directory)
##   step  any of: submodules hooks dirty precommit dependabot baseline pointers branches (default: all, in that order)
##
## A thin orchestrator (r-cto-dev174): it composes git-submodule.sh,
## github-sweep.sh and bump-submodule-pointers.sh and adds the two missing
## pieces, a pre-commit autoupdate and a baseline refresh. Scope is org-owned
## repos only (HYGIENE_ORGS, default "tne-ai richtong"); upstream forks are skipped.
## Every change goes through a throwaway worktree off origin/main and a PR,
## except the hooks step, which only installs git hooks locally (r-cto-dev181):
## it reports repos whose pre-commit (and commit-msg or pre-push, when the
## config uses them) hook is missing, and runs pre-commit install only under -f.
## The dirty step (r-cai-ethos16) only reports: it lists each repo whose
## checkout on the default branch has uncommitted files, because all edits
## belong in a worktree. It never cleans, stashes or moves anything, even under -f.
## The branches step (github-sweep.sh) deletes merged remote branches and closes
## stale Dependabot PRs with -f; it only reports unmerged stale branches.
## It never pushes to main, never uses --admin, bypass variables or force-push.
## Idempotent: with nothing to do each step prints "clean".
set -ueo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APPLY=false
VERBOSE=false
UMBRELLA="."
ORGS="${HYGIENE_ORGS:-tne-ai richtong}"

usage() {
	sed -n 's/^## \{0,1\}//p' "${BASH_SOURCE[0]}" | sed -n '1,/^$/p;/^usage/,/^$/p' | head -30
}

while getopts "hdvnfC:" opt; do
	case "$opt" in
	h)
		usage
		exit 0
		;;
	d) set -x ;;
	v) VERBOSE=true ;;
	n) APPLY=false ;;
	f) APPLY=true ;;
	C) UMBRELLA="$OPTARG" ;;
	*)
		usage >&2
		exit 2
		;;
	esac
done
shift $((OPTIND - 1))
STEPS=("$@")
[[ ${#STEPS[@]} -gt 0 ]] || STEPS=(submodules hooks dirty precommit dependabot baseline pointers branches)

say() { printf '%s\n' "$*" >&2; }
die() {
	printf 'error: %s\n' "$*" >&2
	exit 1
}
ROOT="$(git -C "$UMBRELLA" rev-parse --show-toplevel 2>/dev/null)" || die "not a git repository: $UMBRELLA"

# owned_repos -> "path slug" lines for the umbrella and each org-owned submodule (extern/ skipped)
owned_repos() {
	local slug org path name url key
	slug=$(git -C "$ROOT" remote get-url origin | sed 's|.*github.com[:/]||;s|\.git$||')
	printf '%s %s\n' "$ROOT" "$slug"
	[[ -f "$ROOT/.gitmodules" ]] || return 0
	git -C "$ROOT" config -f .gitmodules --get-regexp 'submodule\..*\.url' | while read -r key url; do
		name="${key#submodule.}"
		name="${name%.url}"
		path=$(git -C "$ROOT" config -f .gitmodules --get "submodule.$name.path")
		slug=$(sed 's|.*github.com[:/]||;s|\.git$||' <<<"$url")
		# extern/ holds vendored upstream forks: never touch them
		[[ "$path" == extern || "$path" == extern/* ]] && continue
		for org in $ORGS; do
			[[ "$slug" == "$org/"* ]] && printf '%s %s\n' "$ROOT/$path" "$slug"
		done
	done
}

# pr_via_worktree PATH SLUG BRANCH TITLE CMD...  -- run CMD in a worktree off origin/main; PR if it changed anything
pr_via_worktree() {
	local path="$1" slug="$2" branch="$3" title="$4"
	shift 4
	git -C "$path" fetch -q origin 2>/dev/null || {
		say "  $slug: fetch failed, skipped"
		return 0
	}
	if ! $APPLY; then
		say "  $slug: would run '$*' and open PR: $title"
		return 0
	fi
	local base wt
	base=$(git -C "$path" symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null || echo origin/main)
	wt=$(mktemp -d)
	rmdir "$wt"
	git -C "$path" worktree add -q -b "$branch" "$wt" "$base" 2>/dev/null || {
		say "  $slug: branch $branch exists, skipped"
		return 0
	}
	(
		cd "$wt"
		"$@" >/dev/null 2>&1 || true
		if git diff --quiet; then
			say "  $slug: clean"
		else
			git add -A
			git commit -q -m "$title" -m "Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>" &&
				git push -q origin "$branch" &&
				gh pr create --repo "$slug" --head "$branch" --title "$title" \
					--body "Automated hygiene by git-hygiene.sh." >/dev/null &&
				say "  $slug: opened PR: $title"
		fi
	) || say "  $slug: step failed (continuing)"
	git -C "$path" worktree remove --force "$wt" >/dev/null 2>&1 || true
	git -C "$path" branch -D "$branch" >/dev/null 2>&1 || true
}

step_submodules() {
	$APPLY || {
		say "  would run: git-submodule.sh pull -R, fix"
		return 0
	}
	(cd "$ROOT" && "$SCRIPT_DIR/git-submodule.sh" pull -R && "$SCRIPT_DIR/git-submodule.sh" fix)
}

# hook_installed FILE -- true when FILE is a hook script written by pre-commit
hook_installed() { [[ -f "$1" ]] && grep -q 'pre-commit' "$1"; }

# hook_types CONFIG -- the git hook types the config needs, one per line (pre-commit always)
hook_types() {
	echo pre-commit
	grep -Eq 'commit-msg' "$1" && echo commit-msg
	grep -Eq 'pre-push' "$1" && echo pre-push
	return 0
}

# step_hooks -- r-cto-dev181: a repo with .pre-commit-config.yaml must have its hooks installed.
# Hooks live in the common git dir, so every worktree of a repo shares one install.
step_hooks() {
	local path slug cfg dir type missing n=0
	while read -r path slug; do
		cfg="$path/.pre-commit-config.yaml"
		[[ -f "$cfg" ]] || continue
		if [[ -n "$(git -C "$path" config --get core.hooksPath)" ]]; then
			say "  $slug: core.hooksPath is set, skipped"
			continue
		fi
		dir=$(git -C "$path" rev-parse --path-format=absolute --git-path hooks)
		missing=""
		for type in $(hook_types "$cfg"); do
			hook_installed "$dir/$type" || missing="$missing $type"
		done
		if [[ -z "$missing" ]]; then
			$VERBOSE && say "  $slug: hooks installed"
			continue
		fi
		n=$((n + 1))
		if ! $APPLY; then
			say "  $slug: missing hooks:$missing (-f runs pre-commit install)"
			continue
		fi
		command -v pre-commit >/dev/null || {
			say "  $slug: missing hooks:$missing, but pre-commit is not installed"
			continue
		}
		for type in $missing; do
			if (cd "$path" && pre-commit install --hook-type "$type" >/dev/null); then
				say "  $slug: installed $type hook"
			else
				say "  $slug: install of $type failed (continuing)"
			fi
		done
	done < <(owned_repos)
	[[ $n -gt 0 ]] || say "  clean"
}

# step_dirty -- r-cai-ethos16: the checkout on the default branch must stay clean, edits go through a worktree.
# Report only: a person decides what to keep, so nothing is cleaned, stashed or moved.
step_dirty() {
	local path slug branch trunk n total=0
	while read -r path slug; do
		branch=$(git -C "$path" symbolic-ref --short HEAD 2>/dev/null) || continue
		trunk=$(git -C "$path" symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null | sed 's|^origin/||' || true)
		[[ "$branch" == "${trunk:-main}" ]] || continue
		n=$(git -C "$path" status --porcelain | wc -l | tr -d ' ')
		[[ "$n" -gt 0 ]] || continue
		total=$((total + 1))
		say "  $slug: $n uncommitted files on $branch (move them to a worktree; not changed)"
	done < <(owned_repos)
	[[ $total -gt 0 ]] || say "  clean"
}

step_precommit() {
	local path slug
	while read -r path slug; do
		[[ -f "$path/.pre-commit-config.yaml" ]] || continue
		pr_via_worktree "$path" "$slug" "chore/precommit-autoupdate-$(date +%Y%m%d)" \
			"chore(deps): pre-commit autoupdate" pre-commit autoupdate --freeze
	done < <(owned_repos)
}

step_dependabot() {
	local slugs=() path slug flag=-n
	while read -r path slug; do slugs+=("$slug"); done < <(owned_repos)
	$APPLY && flag=-f
	"$SCRIPT_DIR/github-sweep.sh" -o prs "$flag" "${slugs[@]}"
}

step_baseline() {
	local path slug
	while read -r path slug; do
		make -C "$path" -n install-repo >/dev/null 2>&1 || continue
		pr_via_worktree "$path" "$slug" "chore/baseline-refresh-$(date +%Y%m%d)" \
			"chore(baseline): refresh lib baseline" make install-repo
	done < <(owned_repos)
}

step_pointers() {
	local flag=()
	$APPLY && flag=(-y)
	if $VERBOSE; then
		"$SCRIPT_DIR/bump-submodule-pointers.sh" "${flag[@]}" -C "$ROOT"
		return
	fi
	# one line per behind submodule, then a count; -v shows every commit
	"$SCRIPT_DIR/bump-submodule-pointers.sh" "${flag[@]}" -C "$ROOT" |
		awk '/^[^ ].* [0-9a-f]+\.\.[0-9a-f]+ \(/ { n++ } /^[^ ]/ { print } END { print n+0 " submodule pointers behind (-v lists commits)" }'
}

# branches: delete merged remote branches, report stale ones, close stale Dependabot PRs
step_branches() {
	local slugs=() path slug sweep_mode=-n
	while read -r path slug; do slugs+=("$slug"); done < <(owned_repos)
	$APPLY && sweep_mode=-f
	"$SCRIPT_DIR/github-sweep.sh" -o branches "$sweep_mode" "${slugs[@]}"
}

for s in "${STEPS[@]}"; do
	case "$s" in submodules | hooks | dirty | precommit | dependabot | baseline | pointers | branches) ;; *) die "unknown step: $s" ;; esac
	say "== $s"
	"step_$s"
done
