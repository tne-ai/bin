#!/usr/bin/env bash
## branch-sweep.sh -- sweep remote branches and stale Dependabot PRs on GitHub repos
##
## usage: branch-sweep.sh [-h] [-d] [-v] [-n] [-f] [-s days] [-p days] owner/repo...
##   -h  print this help
##   -d  debug (set -x)
##   -v  verbose
##   -n  dry run: report only (this is the DEFAULT)
##   -f  apply: delete merged branches, close stale Dependabot PRs
##   -s  days without a commit before a branch counts as STALE (default 90)
##   -p  days before an open Dependabot PR is closed as stale (default 30)
##
## Per remote branch (the default branch, gh-pages and branches with an open PR
## are skipped):
##   DELETE  zero commits ahead, or its PR is already merged (-f deletes it)
##   STALE   unmerged and untouched past -s days (report only, never deleted)
##   KEEP    anything else
## Open Dependabot PRs older than -p days are closed with -f; Dependabot opens
## a fresh one if the bump is still needed.
##
## Never deletes an unmerged branch, never uses --admin or a force-push.
set -ueo pipefail

APPLY=false
VERBOSE=false
STALE_DAYS=90
PR_DAYS=30

usage() {
	sed -n 's/^## \{0,1\}//p' "${BASH_SOURCE[0]}" | sed -n '1,/^$/p;/^usage/,/^$/p' | head -30
}

while getopts "hdvnfs:p:" opt; do
	case "$opt" in
	h)
		usage
		exit 0
		;;
	d) set -x ;;
	v) VERBOSE=true ;;
	n) APPLY=false ;;
	f) APPLY=true ;;
	s) STALE_DAYS="$OPTARG" ;;
	p) PR_DAYS="$OPTARG" ;;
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

sweep_dependabot() {
	local slug="$1" n created age count=0
	while read -r n created; do
		age=$(age_days "$created")
		[[ "$age" -ge "$PR_DAYS" ]] || continue
		count=$((count + 1))
		if $APPLY; then
			gh pr close "$n" --repo "$slug" --comment "Closing stale Dependabot PR (older than $PR_DAYS days). Dependabot will open a fresh one if the bump is still needed." >/dev/null &&
				say "  $slug: closed #$n (${age}d)"
		else
			say "  $slug: would close Dependabot PR #$n (${age}d)"
		fi
	done < <(gh pr list --repo "$slug" --state open --author 'app/dependabot' --limit 200 --json number,createdAt --jq '.[]|"\(.number) \(.createdAt)"')
	say "  $slug: dependabot PRs: $count stale"
}

for slug in "$@"; do
	say "== $slug"
	sweep_branches "$slug"
	sweep_dependabot "$slug"
done
