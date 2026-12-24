#!/usr/bin/env bash
## github-sweep.sh -- sweep remote branches and Dependabot PRs on GitHub repos (r-cto-dev187)
##
## usage: github-sweep.sh [-h] [-d] [-v] [-n] [-f] [-o part] [-s days] [-p days] [-m policy] owner/repo...
##   -h  print this help
##   -d  debug (set -x)
##   -v  verbose
##   -n  dry run: report only (this is the DEFAULT)
##   -f  apply: delete merged branches, close stale PRs, queue merges
##   -o  part: branches | prs | all (default all)
##   -s  days without a commit before a branch counts as STALE (default 90)
##   -p  days before an open Dependabot PR is closed as stale (default 30)
##   -m  merge policy: patch | minor (default) | none.  Majors never auto-merge.
##
## branches: per remote branch (default branch, gh-pages and branches with an
##   open PR are skipped)
##     DELETE  zero commits ahead, or its PR is already merged (-f deletes it)
##     STALE   unmerged and untouched past -s days (report only, never deleted)
##     KEEP    anything else
## prs: per open Dependabot PR
##     CLOSE   older than -p days (-f closes it; Dependabot reopens a fresh one)
##     MERGE   within -m policy with no failing checks (-f updates the branch and
##             queues a squash auto-merge, one PR at a time: strict up-to-date
##             branch protection makes parallel merges race back to BEHIND)
##
## Never deletes an unmerged branch, never uses --admin or a force-push. A blocked
## PR is reported and skipped; the script keeps going.
set -ueo pipefail

APPLY=false
VERBOSE=false
PART=all
STALE_DAYS=90
PR_DAYS=30
POLICY=minor

usage() {
	sed -n 's/^## \{0,1\}//p' "${BASH_SOURCE[0]}" | sed -n '1,/^$/p;/^usage/,/^$/p' | head -30
}

while getopts "hdvnfo:s:p:m:" opt; do
	case "$opt" in
	h)
		usage
		exit 0
		;;
	d) set -x ;;
	v) VERBOSE=true ;;
	n) APPLY=false ;;
	f) APPLY=true ;;
	o) PART="$OPTARG" ;;
	s) STALE_DAYS="$OPTARG" ;;
	p) PR_DAYS="$OPTARG" ;;
	m) POLICY="$OPTARG" ;;
	*)
		usage >&2
		exit 2
		;;
	esac
done
shift $((OPTIND - 1))
[[ $# -gt 0 ]] || {
	usage >&2
	exit 2
}
[[ "$STALE_DAYS" =~ ^[0-9]+$ && "$PR_DAYS" =~ ^[0-9]+$ ]] || {
	echo "error: -s and -p take whole days" >&2
	exit 2
}
case "$POLICY" in patch | minor | none) ;; *)
	echo "error: policy must be patch, minor or none" >&2
	exit 2
	;;
esac
case "$PART" in branches | prs | all) ;; *)
	echo "error: -o must be branches, prs or all" >&2
	exit 2
	;;
esac

say() { printf '%s\n' "$*" >&2; }
log() { $VERBOSE && say "$*" || true; }

# age_days ISO8601 -> whole days since that time (UTC)
age_days() {
	local t0 now
	t0=$(date -u -d "$1" +%s 2>/dev/null || date -u -j -f '%Y-%m-%dT%H:%M:%SZ' "$1" +%s)
	now=$(date -u +%s)
	echo $(((now - t0) / 86400))
}

sweep_branches() {
	local slug="$1" default b ahead merged age open delete=0 stale=0 keep=0
	default=$(gh api "repos/$slug" --jq .default_branch) || return 0
	while read -r b; do
		[[ "$b" == "$default" || "$b" == gh-pages ]] && continue
		open=$(gh pr list --repo "$slug" --head "$b" --state open --json number --jq length)
		[[ "$open" -gt 0 ]] && {
			keep=$((keep + 1))
			continue
		}
		ahead=$(gh api "repos/$slug/compare/$default...$b" --jq .ahead_by 2>/dev/null || echo 1)
		merged=$(gh pr list --repo "$slug" --head "$b" --state merged --json number --jq length)
		if [[ "$ahead" -eq 0 || "$merged" -gt 0 ]]; then
			delete=$((delete + 1))
			if $APPLY; then
				gh api -X DELETE "repos/$slug/git/refs/heads/$b" >/dev/null && say "  $slug: deleted merged branch $b"
			else
				say "  $slug: would delete merged branch $b"
			fi
			continue
		fi
		age=$(age_days "$(gh api "repos/$slug/commits/$b" --jq .commit.committer.date)")
		if [[ "$age" -ge "$STALE_DAYS" ]]; then
			stale=$((stale + 1))
			say "  $slug: STALE $b (${age}d, $ahead ahead, report only)"
		else
			keep=$((keep + 1))
			log "  $slug: keep $b (${age}d, $ahead ahead)"
		fi
	done < <(gh api --paginate "repos/$slug/branches" --jq '.[].name')
	say "  $slug: branches: $delete merged, $stale stale, $keep kept"
}

# bump_kind TITLE -> patch|minor|major|unknown, from "from X to Y" in the title
bump_kind() {
	local t="$1" from to
	from=$(sed -n 's/.* from \([0-9][0-9A-Za-z.+-]*\) to .*/\1/p' <<<"$t")
	to=$(sed -n 's/.* to \([0-9][0-9A-Za-z.+-]*\).*/\1/p' <<<"$t")
	[[ -n "$from" && -n "$to" ]] || {
		echo unknown
		return
	}
	local f1 f2 t1 t2
	IFS=. read -r f1 f2 _ <<<"$from"
	IFS=. read -r t1 t2 _ <<<"$to"
	if [[ "${f1%%[!0-9]*}" != "${t1%%[!0-9]*}" ]]; then
		echo major
	elif [[ "${f2:-0}" != "${t2:-0}" ]]; then
		echo minor
	else
		echo patch
	fi
}

allowed() { # kind -> 0 if policy allows it
	case "$POLICY:$1" in
	none:*) return 1 ;;
	patch:patch) return 0 ;;
	minor:patch | minor:minor) return 0 ;;
	*) return 1 ;;
	esac
}

queued=0 skipped=0 closed=0
sweep_prs() {
	local slug="$1" num title created kind age failing prs
	prs=$(gh pr list --repo "$slug" --state open --author 'app/dependabot' --limit 200 \
		--json number,title,createdAt --jq '.[]|[.number,.title,.createdAt]|@tsv')
	[[ -n "$prs" ]] || {
		say "  $slug: no Dependabot PRs"
		return 0
	}
	while IFS=$'\t' read -r num title created; do
		age=0
		[[ -z "$created" ]] || age=$(age_days "$created")
		if [[ "$age" -ge "$PR_DAYS" ]]; then
			closed=$((closed + 1))
			if $APPLY; then
				gh pr close "$num" --repo "$slug" --comment "Closing stale Dependabot PR (older than $PR_DAYS days). Dependabot will open a fresh one if the bump is still needed." >/dev/null &&
					say "  $slug: closed #$num (${age}d)"
			else
				say "  $slug: would close #$num (${age}d): $title"
			fi
			continue
		fi
		kind=$(bump_kind "$title")
		if ! allowed "$kind"; then
			say "  $slug: skip #$num ($kind): $title"
			skipped=$((skipped + 1))
			continue
		fi
		failing=$(gh pr view "$num" --repo "$slug" --json statusCheckRollup \
			--jq '[.statusCheckRollup[]?|select(.conclusion=="FAILURE" or .conclusion=="CANCELLED" or .conclusion=="TIMED_OUT")]|length' 2>/dev/null)
		if [[ "$failing" != "0" ]]; then
			say "  $slug: skip #$num (failing checks): $title"
			skipped=$((skipped + 1))
			continue
		fi
		if ! $APPLY; then
			say "  $slug: would merge #$num ($kind): $title"
			continue
		fi
		log "update-branch #$num"
		gh pr update-branch "$num" --repo "$slug" >/dev/null 2>&1 || log "update-branch #$num: nothing to do"
		if gh pr merge "$num" --repo "$slug" --auto --squash >/dev/null 2>&1; then
			say "  $slug: queued #$num ($kind): $title"
			queued=$((queued + 1))
		else
			say "  $slug: blocked #$num: $title"
			skipped=$((skipped + 1))
		fi
	done <<<"$prs"
}

for slug in "$@"; do
	say "== $slug"
	[[ "$PART" == prs ]] || sweep_branches "$slug"
	[[ "$PART" == branches ]] || sweep_prs "$slug"
done
[[ "$PART" == branches ]] || say "prs: queued=$queued skipped=$skipped closed=$closed"
