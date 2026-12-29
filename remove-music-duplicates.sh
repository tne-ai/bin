#!/usr/bin/env bash
## vim: set noet ts=4 sw=4:
##
## Find and remove duplicate tracks in Apple Music (macOS only)
##
## Goal: mirror Apple's own match rules and leave no duplicates.
## Apple matches a song by audio fingerprint and serves its own 256 kbps AAC, but it never deletes or replaces your local file (Apple Music User Guide, cached 2026-12-27), so a matched song stays in the library twice until something removes the extra. This script removes it, keeping the copy Apple would deliver.
##
## Duplicate: same name, artist and album, durations within duration_tolerance_s (10 s).
## Why 10 s: the exact title+album already separates live, edit and remaster versions, so the
## duration test only guards one title twice on one album ("Intro"), and re-encodes of one
## song differ by seconds (seen 1.2 s and 2.0 s). See plans/2026-12-27-music-dedupe-tolerance.md.
## Which copy to keep is a table, remove-music-duplicates.yaml (r-cto-dev123), default order:
##   Matched AAC > Uploaded MP3 > other MP3 (local-only etc.), unless the MP3 is the better sound:
##   AAC counts as bit rate / 0.7. Purchased, Apple Music, HLS streams, lossless and video are
##   never touched; a kind no rule matches is UNMATCHED (skipped, you are asked what to do, -k shows them all).
## An unresolved entry (no kind or length, Time column "Continuous") with an identical playable normal track
## (same name, artist and album) and no file of its own is deleted; with none, it is left alone and reported
## as a WARN row and in the summary. See plans/2026-12-27-music-dedupe-unresolved-entries.md.
## A "no longer available" entry (Apple retired it, it plays nothing) is deleted when another copy of the song
## plays on the same album ("The" ignored); a copy only on another album is a WARN row, none at all a GONE row.
## See plans/2026-12-28-music-dedupe-delisted.md.
## Dry run by default: the CSV goes to stdout (or -o file), the summary and a random
## spot check of -s groups go to stderr. -f backs up the library, then deletes at most -l.
##
## Why a 256 kbps Matched AAC may replace a 320 kbps MP3 (evidence is informal;
## no controlled public test of this exact pairing exists as of 2026-12):
##  - Personal Hydrogenaudio test: Apple AAC ~192 kbps vs LAME MP3 V2/V0/320.
##    Commenters said AAC 192 beat MP3 at ~260-320 kbps; V0 safer than CBR 320.
##    https://hydrogenaudio.org/index.php/topic,121579.0.html
##  - Hydrogenaudio only runs public tests at 96 and 128 kbps:
##    https://wiki.hydrogenaudio.org/index.php/Hydrogenaudio_Listening_Tests
##    https://listening-tests.hydrogenaud.io/sebastian/mf-128-1/results.htm
##  - 2007 MaximumPC double-blind test, AAC 128 vs 256 kbps: the difference was
##    only noticeable if you listened for it (no MP3 in that test):
##    https://blog.birdhouse.org/2007/06/02/maximumpc-puts-256kbps-aac-to-the-test/
##  - Spectrograms: AAC LC 256 kbps close to the lossless original; 320 kbps
##    MP3 showed a ~20 kHz cutoff (shape only, not proof of audibility):
##    https://discussions.apple.com/thread/251994497
## Re-downloading a Matched file comes from Apple's catalog master, so it is not
## a second lossy encode of your MP3. Converting the MP3 yourself would be.
## ABX a few tracks on your own gear if it matters.
##
##@author Rich Tong
##@returns 0 on success
#
# To enable compatibility with bashdb instead of set -e
# https://marketplace.visualstudio.com/items?itemName=rogalmic.bash-debug
# use the trap on ERR
set -u && SCRIPTNAME="$(basename "${BASH_SOURCE[0]}")"
SCRIPT_DIR=${SCRIPT_DIR:=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)}
# this replace set -e by running exit on any error use for bashdb
trap 'exit $?' ERR
DEBUGGING="${DEBUGGING:-false}"
VERBOSE="${VERBOSE:-false}"
FORCE="${FORCE:-false}"
KINDS="${KINDS:-false}"
VERIFY="${VERIFY:-true}"
LIMIT="${LIMIT:-25}"
REPORT="${REPORT:-""}"
SPOT="${SPOT:-5}"
ARTIST="${ARTIST:-}"
ALBUM="${ALBUM:-}"
RULES="${RULES:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/remove-music-duplicates.yaml}"
OPTIND=1
export FLAGS="${FLAGS:-""}"
while getopts "hdvnfkVa:b:l:o:r:s:" opt; do
	case "$opt" in
	h)
		cat <<-EOF
			Find and remove duplicate tracks in Apple Music
			    usage: $SCRIPTNAME [ flags ]
			    flags: -h help
			        -d debug $($DEBUGGING && echo "off" || echo "on")
			        -v verbose $($VERBOSE && echo "off" || echo "on")
			        -n dry run: write the CSV report only (default)
			        -f force: back up the library, then delete the DELETE rows
			        -k kinds: list every kind and cloud status in the library, the rule each reaches
			           and whether it is protect, dedupe or UNMATCHED (no rule); changes nothing
			        -V skip the check after -f (default: rescan, confirm every keeper is present and no
			           duplicates beyond the -l limit remain; exit 1 if not)
			        -a only artists containing this text, case-insensitive (default: all)
			        -b only albums containing this text, case-insensitive (default: all)
			        -l max tracks to delete per run (default: $LIMIT)
			        -o write the CSV report to this file (default: stdout)
			        -s duplicate groups to spot check at random (default: $SPOT)
			        -r rules table, which copy to keep (default: $RULES)

			The keep order is the table in remove-music-duplicates.yaml (edit it, not the code).
			Default: Matched AAC > Uploaded MP3 > other MP3; all else is never touched.
			Tracks no rule matches are UNMATCHED: skipped, then you are asked to protect them or give a rank; the answer is added to the table.

			256 kbps AAC vs 320 kbps MP3 (informal evidence only):
			    https://hydrogenaudio.org/index.php/topic,121579.0.html
			    https://wiki.hydrogenaudio.org/index.php/Hydrogenaudio_Listening_Tests
			    https://blog.birdhouse.org/2007/06/02/maximumpc-puts-256kbps-aac-to-the-test/
			    https://discussions.apple.com/thread/251994497
		EOF
		exit 0
		;;
	d)
		# invert the variable when flag is set
		DEBUGGING="$($DEBUGGING && echo false || echo true)"
		export DEBUGGING
		;;
	v)
		VERBOSE="$($VERBOSE && echo false || echo true)"
		export VERBOSE
		# add the -v which works for many commands
		if $VERBOSE; then export FLAGS+=" -v "; fi
		;;
	n)
		FORCE=false
		;;
	f)
		FORCE=true
		;;
	k)
		KINDS=true
		;;
	V)
		VERIFY=false
		;;
	a)
		ARTIST="$OPTARG"
		;;
	b)
		ALBUM="$OPTARG"
		;;
	l)
		LIMIT="$OPTARG"
		;;
	o)
		REPORT="$OPTARG"
		;;
	s)
		SPOT="$OPTARG"
		;;
	r)
		RULES="$OPTARG"
		;;
	*)
		echo "not flag -$opt" >&2
		exit 1
		;;
	esac
done
shift $((OPTIND - 1))
# shellcheck disable=SC1091
if [[ -e "$SCRIPT_DIR/include.sh" ]]; then source "$SCRIPT_DIR/include.sh"; fi
source_lib lib-mac.sh lib-util.sh

if ! in_os mac; then
	log_error 1 "Apple Music scripting needs macOS"
fi
if ! [[ $LIMIT =~ ^[0-9]+$ && $SPOT =~ ^[0-9]+$ ]]; then
	log_error 1 "limit and spot check must be whole numbers, got limit=$LIMIT spot=$SPOT"
fi

if ! command -v yq >/dev/null; then
	log_error 1 "yq is needed to read the rules table: brew install yq"
fi
if [[ ! -r $RULES ]]; then
	log_error 1 "cannot read rules table $RULES"
fi
RULES_JSON="$(mktemp "${TMPDIR:-/tmp}/remove-music-duplicates-rules.XXXXXX")"
CSV="${REPORT:-$(mktemp "${TMPDIR:-/tmp}/remove-music-duplicates-csv.XXXXXX")}"
UNMATCHED="$(mktemp "${TMPDIR:-/tmp}/remove-music-duplicates-unmatched.XXXXXX")"
trap 'rm -f "$RULES_JSON" "$UNMATCHED"; [[ -n $REPORT ]] || rm -f "$CSV"' EXIT
yq -o=json "$RULES" >"$RULES_JSON" || log_error 1 "bad rules table $RULES"

MODE=report
if $KINDS; then
	MODE=kinds
elif $FORCE; then
	MODE=apply
	mac_music_backup >/dev/null || log_error 1 "library backup failed, not deleting"
fi
log_verbose "mode=$MODE limit=$LIMIT spot=$SPOT artist=${ARTIST:-*} album=${ALBUM:-*} report=${REPORT:-stdout}"

# the summary and spot check go to stderr so stdout is only the CSV
SUMMARY="$(mac_jxa "$SCRIPT_DIR/remove-music-duplicates.js" "$MODE" "$RULES_JSON" "$CSV" "$LIMIT" "$SPOT" "$ARTIST" "$ALBUM" "$UNMATCHED" "$($VERIFY && echo 1 || echo 0)")"
echo "$SUMMARY" >&2
if [[ -z $REPORT ]]; then cat "$CSV"; fi
VERIFY_FAILED=false
if [[ $SUMMARY == *"VERIFY FAILED"* ]]; then VERIFY_FAILED=true; fi
# Tracks no rule matches were skipped (never touched). Ask what to do with each kind and write
# the answer to the rules table, so the next run handles it.

# print $1 as a regex that matches only that text
regex_escape() { printf '%s' "$1" | sed 's/[][\\.*+?(){}|^$]/\\&/g'; }

# append a rule for kind $1 and cloud status $2 to the rules table; $3 is protect or a rank
add_rule() {
	local kind="$1" cloud="$2" how="$3" name
	name="added-$(printf '%s-%s' "$kind" "$cloud" | tr -c 'A-Za-z0-9\n' '-' | tr '[:upper:]' '[:lower:]')"
	K="^$(regex_escape "$kind")\$" C="^$(regex_escape "$cloud")\$" N="$name" W="$how" yq -i '
		.rules += [{"name": strenv(N), "kind": strenv(K), "cloud": strenv(C), "why": "added when asked"}] |
		(.rules[-1] | select(strenv(W) == "protect")).protect = true |
		(.rules[-1] | select(strenv(W) != "protect")).rank = (strenv(W) | tonumber) |
		.rules[-1] style="flow"' "$RULES"
}

if [[ -s $UNMATCHED ]]; then
	while IFS=$'\t' read -r kind cloud count <&3; do
		echo "No rule matches kind \"$kind\" with cloud status \"$cloud\" ($count tracks); they were skipped." >&2
		printf '  [p]rotect (never touch), a rank number to deduplicate at (0 is kept first), or [s]kip for now: ' >&2
		answer=""
		# no answer within a minute (a cron job, a background run) means skip, never hang
		read -r -t 60 answer || answer=s
		case "$answer" in
		p | P) add_rule "$kind" "$cloud" protect && echo "  added a protect rule to $RULES" >&2 ;;
		[0-9]*) add_rule "$kind" "$cloud" "$answer" && echo "  added a rank $answer rule to $RULES" >&2 ;;
		*) echo "  skipped, you will be asked again next run" >&2 ;;
		esac
	done 3<"$UNMATCHED"
fi
$VERIFY_FAILED && log_error 1 "post-delete check failed, see the summary above"
exit 0
