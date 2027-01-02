#!/usr/bin/env bash
## github-sweep.sh -- sweep remote branches and Dependabot PRs on GitHub repos (r-cto-dev187)
##
## usage: github-sweep.sh [-h] [-d] [-v] [-n] [-f] [-M] [-o part] [-P author] [-s days] [-p days] [-m policy] owner/repo...
##   -h  print this help
##   -d  debug (set -x)
##   -v  verbose
##   -n  dry run: report only (this is the DEFAULT)
##   -f  apply: delete merged branches, close stale PRs, queue merges
##   -M  merged only: delete a branch only when its PR merged (keep closed-PR and zero-ahead)
##   -o  part: branches | prs | all (default all)
##   -P  author regex: open a PR for each no-PR branch by that author (see below)
##   -s  days without a commit before a branch counts as STALE (default 90)
##   -p  days before an open Dependabot PR is closed as stale (default 30)
##   -m  merge policy: patch | minor (default) | none.  Majors never auto-merge.
##
## branches: per remote branch (default branch, gh-pages and branches with an
##   open PR are skipped)
##     DELETE  its tip is the head of a merged PR, or of a PR closed unmerged (the
##             commits stay at refs/pull/N/head, verified first), or it is zero
##             commits ahead (-f deletes it)
##     REVIEW  has commits after its PR closed or merged (report only)
##     STALE   no PR, unmerged, untouched past -s days (report only, never deleted)
##     KEEP    anything else
##   With -P 'regex', a no-PR branch whose last commit author matches gets a PR (-f
##   opens it, others are never touched). It is DRAFT when it adds files the default
##   branch lacks (owner decides), else it is opened and closed as superseded, so
##   the commits stay at refs/pull/N/head and the next run deletes the branch.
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
AUTHOR=
MERGED_ONLY=false

usage() {
	sed -n 's/^## \{0,1\}//p' "${BASH_SOURCE[0]}" | sed -n '1,/^$/p;/^usage/,/^$/p' | head -30
}

while getopts "hdvnfMo:P:s:p:m:" opt; do
	case "$opt" in
	h)
		usage
		exit 0
		;;
	d) set -x ;;
	v) VERBOSE=true ;;
	n) APPLY=false ;;
	f) APPLY=true ;;
	M) MERGED_ONLY=true ;;
	o) PART="$OPTARG" ;;
	P) AUTHOR="$OPTARG" ;;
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

# delete_branch SLUG BRANCH WHY -- delete a remote branch only with -f
delete_branch() {
	if $APPLY; then
		gh api -X DELETE "repos/$1/git/refs/heads/$2" >/dev/null && say "  $1: deleted $2 ($3)"
	else
		say "  $1: would delete $2 ($3)"
	fi
}

# pr_for_branch SLUG BRANCH DEFAULT AHEAD -- -P: give a no-PR branch a PR record.
# Adds a file the default branch lacks, or touches over 100 files: draft PR for the owner.
# Otherwise superseded: open and close at once (commits kept at refs/pull/N/head).
pr_for_branch() {
	local slug="$1" b="$2" default="$3" ahead="$4" files f missing=0 title body url
	files=$(gh api "repos/$slug/compare/$default...$b" --jq '.files|length' 2>/dev/null || echo 999)
	if [[ "$files" -gt 100 ]]; then
		missing=1
	else
		while read -r f; do
			[[ -n "$f" ]] || continue
			gh api "repos/$slug/contents/$f?ref=$default" >/dev/null 2>&1 || {
				missing=1
				break
			}
		done < <(gh api "repos/$slug/compare/$default...$b" --jq '.files[]|select(.status=="added")|.filename' 2>/dev/null)
	fi
	title=$(gh api "repos/$slug/commits/$b" --jq '.commit.message|split("\n")[0]')
	if [[ "$missing" -eq 1 ]]; then
		say "  $slug: DRAFT PR for $b ($ahead ahead, adds files $default lacks)"
		$APPLY || return 0
		body="Opened by github-sweep.sh -P: $ahead commit(s) not in $default and files $default lacks. Owner decides: rebase and merge, or close (commits stay at refs/pull/N/head)."
		gh pr create --repo "$slug" --head "$b" --base "$default" --draft --title "$title" --body "$body" >/dev/null
	else
		say "  $slug: SUPERSEDED $b ($ahead ahead, every added file is in $default)"
		$APPLY || return 0
		body="Opened by github-sweep.sh -P to give this branch a PR record. Every file it adds is already in $default. Closing; commits stay at refs/pull/N/head."
		url=$(gh pr create --repo "$slug" --head "$b" --base "$default" --title "$title" --body "$body") &&
			gh pr close "$url" --comment "Superseded: all content is in $default. Closed by github-sweep.sh -P." >/dev/null
	fi
}

sweep_branches() {
	local slug="$1" default prs b sha state num oid ahead age delete=0 review=0 stale=0 keep=0 line
	default=$(gh api "repos/$slug" --jq .default_branch) || return 0
	# one call for every PR: branch, state, number, head sha
	prs=$(gh pr list --repo "$slug" --state all --limit 3000 \
		--json headRefName,state,number,headRefOid --jq '.[]|[.headRefName,.state,.number,.headRefOid]|@tsv')
	while IFS=$'\t' read -r b sha; do
		[[ "$b" == "$default" || "$b" == gh-pages ]] && continue
		if awk -F'\t' -v b="$b" '$1==b && $2=="OPEN"{f=1} END{exit !f}' <<<"$prs"; then
			keep=$((keep + 1))
			continue
		fi
		# a PR whose head is exactly this branch tip: merged (squash leaves the branch) or closed
		line=$(awk -F'\t' -v b="$b" -v s="$sha" '$1==b && $4==s{print $2"\t"$3; exit}' <<<"$prs")
		if [[ -n "$line" ]]; then
			IFS=$'\t' read -r state num <<<"$line"
			if [[ "$state" == MERGED ]]; then
				delete=$((delete + 1))
				delete_branch "$slug" "$b" "merged in #$num"
				continue
			fi
			if $MERGED_ONLY; then
				keep=$((keep + 1))
				log "  $slug: keep $b (PR #$num closed unmerged, -M)"
				continue
			fi
			# closed unmerged: GitHub keeps the commits at refs/pull/N/head, so nothing is lost
			oid=$(gh api "repos/$slug/git/ref/pull/$num/head" --jq .object.sha 2>/dev/null || true)
			if [[ "$oid" == "$sha" ]]; then
				delete=$((delete + 1))
				delete_branch "$slug" "$b" "PR #$num closed, kept at refs/pull/$num/head"
				continue
			fi
		fi
		ahead=$(gh api "repos/$slug/compare/$default...$b" --jq .ahead_by 2>/dev/null || echo 1)
		if [[ "$ahead" -eq 0 ]] && ! $MERGED_ONLY; then
			delete=$((delete + 1))
			delete_branch "$slug" "$b" "zero commits ahead"
			continue
		fi
		if awk -F'\t' -v b="$b" '$1==b{f=1} END{exit !f}' <<<"$prs"; then
			review=$((review + 1))
			say "  $slug: REVIEW $b (commits after its PR closed or merged, report only)"
			continue
		fi
		if [[ -n "$AUTHOR" && "$(gh api "repos/$slug/commits/$b" --jq .commit.author.name)" =~ ^($AUTHOR)$ ]]; then
			pr_for_branch "$slug" "$b" "$default" "$ahead"
			continue
		fi
		age=$(age_days "$(gh api "repos/$slug/commits/$b" --jq .commit.committer.date)")
		if [[ "$age" -ge "$STALE_DAYS" ]]; then
			stale=$((stale + 1))
			say "  $slug: STALE $b (${age}d, $ahead ahead, no PR, report only)"
		else
			keep=$((keep + 1))
			log "  $slug: keep $b (${age}d, $ahead ahead)"
		fi
	done < <(gh api --paginate "repos/$slug/branches" --jq '.[]|[.name,.commit.sha]|@tsv')
	say "  $slug: branches: $delete deletable, $review review, $stale stale, $keep kept"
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
