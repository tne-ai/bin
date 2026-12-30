#!/usr/bin/env bash
## vim: set noet ts=4 sw=4:
##
## Turn Billboard chart-snapshot albums in Apple Music into playlists (macOS only)
##
## Goal: one atomic track per song, so a chart snapshot is a playlist and not a copy of the music.
## Each snapshot album ("Billboard 100 2012-01-28") is one week of a chart, so the same song is in
## the library once per week. This makes one composite playlist per year ("Billboard 100 2015" from
## every album dated 2015), or one per snapshot with playlists.group_by: album in the rules table. Every entry points at ONE
## atomic track per song: the original (same name and artist on a non-snapshot album, not protected,
## playable, chosen with the rules in remove-music-duplicates.yaml), otherwise the best snapshot copy,
## which then stays as that song's atomic track.
##
## Safety: dry run by default. -f backs up the library first. It never deletes a track and never
## touches a playlist that already exists unless -c says so, so a rerun continues where the last stopped.
##
## Output: the CSV (stdout or -o) lists every entry as ORIGINAL, ATOMIC or SHARED (a copy in another
## snapshot is the atomic one, so this row is redundant once the playlists exist). -f makes at most
## -l new playlists and checks each holds every entry.
##
## Usage: see -h. Config: the rules table (-r). Exit: 0 ok, 1 a playlist check failed.
##
##@author Rich Tong
##@returns 0 on success
set -u && SCRIPTNAME="$(basename "${BASH_SOURCE[0]}")"
SCRIPT_DIR=${SCRIPT_DIR:=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)}
trap 'exit $?' ERR
DEBUGGING="${DEBUGGING:-false}"
VERBOSE="${VERBOSE:-false}"
FORCE="${FORCE:-false}"
LIMIT="${LIMIT:-5}"
REPORT="${REPORT:-""}"
PATTERN="${PATTERN:-""}"
COLLIDE="${COLLIDE:-""}"
RULES="${RULES:-$SCRIPT_DIR/remove-music-duplicates.yaml}"
OPTIND=1
export FLAGS="${FLAGS:-""}"
while getopts "hdvnfa:c:l:o:r:" opt; do
	case "$opt" in
	h)
		cat <<-EOF
			Turn Billboard snapshot albums into playlists of atomic tracks
			    usage: $SCRIPTNAME [ flags ]
			    flags: -h help
			        -d debug $($DEBUGGING && echo "off" || echo "on")
			        -v verbose $($VERBOSE && echo "off" || echo "on")
			        -n dry run: write the CSV report only (default)
			        -f force: back up the library, then make the playlists
			        -a album regex that marks a snapshot, case-insensitive (default: built from playlists.chart_number in the rules table, Billboard plus a round number)
			        -c name already taken: skip, prefix or replace (default: playlists.on_collision in the rules table, skip)
			        -l max new playlists per run (default: $LIMIT)
			        -o write the CSV report to this file (default: stdout)
			        -r rules table, which tracks are protected (default: $RULES)

			Never deletes a track. A playlist whose name is taken is left alone and warned about,
			unless -c prefix (make prefix + name) or -c replace (delete that playlist and remake it).
		EOF
		exit 0
		;;
	d)
		DEBUGGING="$($DEBUGGING && echo false || echo true)"
		export DEBUGGING
		;;
	v)
		VERBOSE="$($VERBOSE && echo false || echo true)"
		export VERBOSE
		if $VERBOSE; then export FLAGS+=" -v "; fi
		;;
	n)
		FORCE=false
		;;
	f)
		FORCE=true
		;;
	a)
		PATTERN="$OPTARG"
		;;
	c)
		COLLIDE="$OPTARG"
		;;
	l)
		LIMIT="$OPTARG"
		;;
	o)
		REPORT="$OPTARG"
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
if ! [[ $LIMIT =~ ^[0-9]+$ ]]; then
	log_error 1 "limit must be a whole number, got $LIMIT"
fi
if [[ -n $COLLIDE && ! $COLLIDE =~ ^(skip|prefix|replace)$ ]]; then
	log_error 1 "collision mode must be skip, prefix or replace, got $COLLIDE"
fi
if ! command -v yq >/dev/null; then
	log_error 1 "yq is needed to read the rules table: brew install yq"
fi
if [[ ! -r $RULES ]]; then
	log_error 1 "cannot read rules table $RULES"
fi
RULES_JSON="$(mktemp "${TMPDIR:-/tmp}/apple-music-billboard-playlists-rules.XXXXXX")"
CSV="${REPORT:-$(mktemp "${TMPDIR:-/tmp}/apple-music-billboard-playlists-csv.XXXXXX")}"
trap 'rm -f "$RULES_JSON"; [[ -n $REPORT ]] || rm -f "$CSV"' EXIT
yq -o=json "$RULES" >"$RULES_JSON" || log_error 1 "bad rules table $RULES"

MODE=report
if $FORCE; then
	MODE=apply
	mac_music_backup >/dev/null || log_error 1 "library backup failed, not changing the library"
fi
log_verbose "mode=$MODE limit=$LIMIT pattern=$PATTERN report=${REPORT:-stdout}"

# the summary goes to stderr so stdout is only the CSV
SUMMARY="$(mac_jxa "$SCRIPT_DIR/apple-music-billboard-playlists.js" "$MODE" "$RULES_JSON" "$CSV" "$LIMIT" "$PATTERN" "$SCRIPT_DIR" "$COLLIDE")"
echo "$SUMMARY" >&2
if [[ -z $REPORT ]]; then cat "$CSV"; fi
if [[ $SUMMARY == *"VERIFY FAILED"* ]]; then log_error 1 "a playlist is missing entries, see the summary above"; fi
exit 0
