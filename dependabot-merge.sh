#!/usr/bin/env bash
## dependabot-merge.sh -- merge open Dependabot PRs by semver policy (r-cto-dev187)
##
## usage: dependabot-merge.sh [-h] [-d] [-v] [-n] [-f] [-p policy] owner/repo...
##   -h  print this help
##   -d  debug (set -x)
##   -v  verbose
##   -n  dry run: report what would happen (this is the DEFAULT)
##   -f  apply: update each branch and queue a squash auto-merge
##   -p  policy: patch | minor (default) | none.  Majors never auto-merge.
##
## For each repo, lists open PRs authored by dependabot, skips semver-major
## bumps and any PR whose checks are failing, then handles ONE PR at a time:
## `gh pr update-branch` (a normal push) and `gh pr merge --auto --squash`.
## Serial on purpose: strict up-to-date branch protection makes parallel merges
## race each other back to BEHIND.
##
## Never uses --admin, a bypass variable or a force-push. A blocked PR is
## reported and skipped; the script keeps going and exits 0 unless gh itself fails.
set -ueo pipefail

APPLY=false
VERBOSE=false
POLICY=minor

usage() {
	sed -n 's/^## \{0,1\}//p' "${BASH_SOURCE[0]}" | sed -n '1,/^$/p;/^usage/,/^$/p' | head -30
}

while getopts "hdvnfp:" opt; do
	case "$opt" in
	h)
		usage
		exit 0
		;;
	d) set -x ;;
	v) VERBOSE=true ;;
	n) APPLY=false ;;
	f) APPLY=true ;;
	p) POLICY="$OPTARG" ;;
	*)
		usage >&2
		exit 2
		;;
	esac
done
shift $((OPTIND - 1))

case "$POLICY" in patch | minor | none) ;; *)
	echo "error: policy must be patch, minor or none" >&2
	exit 2
	;;
esac
[[ $# -gt 0 ]] || {
	usage >&2
	exit 2
}

log() { $VERBOSE && printf '%s\n' "$*" >&2 || true; }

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

merged=0 skipped=0
for repo in "$@"; do
	echo "== $repo" >&2
	prs=$(gh pr list --repo "$repo" --state open --author 'app/dependabot' --limit 100 \
		--json number,title --jq '.[]|[.number,.title]|@tsv')
	[[ -n "$prs" ]] || {
		echo "clean" >&2
		continue
	}
	while IFS=$'\t' read -r num title; do
		kind=$(bump_kind "$title")
		if ! allowed "$kind"; then
			echo "skip #$num ($kind): $title" >&2
			skipped=$((skipped + 1))
			continue
		fi
		failing=$(gh pr view "$num" --repo "$repo" --json statusCheckRollup \
			--jq '[.statusCheckRollup[]?|select(.conclusion=="FAILURE" or .conclusion=="CANCELLED" or .conclusion=="TIMED_OUT")]|length' 2>/dev/null)
		if [[ "$failing" != "0" ]]; then
			echo "skip #$num (failing checks): $title" >&2
			skipped=$((skipped + 1))
			continue
		fi
		if ! $APPLY; then
			echo "would merge #$num ($kind): $title" >&2
			continue
		fi
		log "update-branch #$num"
		gh pr update-branch "$num" --repo "$repo" >/dev/null 2>&1 || log "update-branch #$num: nothing to do"
		if gh pr merge "$num" --repo "$repo" --auto --squash >/dev/null 2>&1; then
			echo "queued #$num ($kind): $title" >&2
			merged=$((merged + 1))
		else
			echo "blocked #$num: $title" >&2
			skipped=$((skipped + 1))
		fi
	done <<<"$prs"
done
echo "queued=$merged skipped=$skipped" >&2
