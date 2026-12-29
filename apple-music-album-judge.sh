#!/usr/bin/env bash
## vim: set noet ts=4 sw=4:
##
## Judge whether two album names are the same record (macOS music library cleanup)
##
## Goal: "Rumours" and "Rumours (Deluxe Edition)" are one record, "Rumours Live" is not, and no fixed
## rule list tells them apart safely. The script decides the clear cases (same after case, punctuation
## and a leading "The"; no word in common) and asks a model only about the rest, through `claude -p`
## on the subscription login (lib-ai.sh, never pay as you go). Any doubt, error or unreadable
## reply counts as "different", so the dedupe keeps the entry (r-cto-dev213-code-or-ai).
##
## Input: -i a dedupe report CSV; every WARN row that says "only copy is on <album>" is one pair.
## -e FILE runs a fixture file of known pairs instead and fails if a verdict differs from the expected one.
## Output: a CSV (stdout or -o) of artist, album, other, same, reason, source, where source is SAME or DIFFERENT
## (decided by the script), MODEL, CACHE, or UNSURE (no answer, treated as different). Verdicts from the
## model are cached in a JSON file (-c), so a rerun is free and gives the same answer; edit it to overrule one.
## It only reads: it never touches the library or a file.
##
## Usage: see -h. Config: album_judge in the rules table (-r). Exit: 0 ok, 1 a fixture verdict differed.
##
##@author Rich Tong
##@returns 0 on success
set -u && SCRIPTNAME="$(basename "${BASH_SOURCE[0]}")"
SCRIPT_DIR=${SCRIPT_DIR:=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)}
trap 'exit $?' ERR
DEBUGGING="${DEBUGGING:-false}"
VERBOSE="${VERBOSE:-false}"
FORCE="${FORCE:-false}"
CALL_MODEL="${CALL_MODEL:-true}"
INPUT="${INPUT:-""}"
EVAL="${EVAL:-""}"
REPORT="${REPORT:-""}"
MODEL="${MODEL:-""}"
CACHE="${CACHE:-$HOME/.cache/apple-music-album-judge.json}"
RULES="${RULES:-$SCRIPT_DIR/remove-music-duplicates.yaml}"
OPTIND=1
export FLAGS="${FLAGS:-""}"
while getopts "hdvnfi:e:o:c:m:r:" opt; do
	case "$opt" in
	h)
		cat <<-USAGE
			Judge whether two album names are the same record
			    usage: $SCRIPTNAME [ flags ]
			    flags: -h help
			        -d debug $($DEBUGGING && echo "off" || echo "on")
			        -v verbose $($VERBOSE && echo "off" || echo "on")
			        -n dry run: decide only what the script can, ask no model (the rest is UNSURE)
			        -f force: ignore the cache and ask the model again
			        -i dedupe report CSV to read the album pairs from
			        -e fixture file of known pairs (artist, A, B, same|different, tab separated); exit 1 on a miss
			        -o write the CSV to this file (default: stdout)
			        -c verdict cache (default: $CACHE)
			        -m model (default: album_judge.model in the rules table)
			        -r rules table (default: $RULES)

			Read only. A doubt counts as different, so nothing is ever merged on a guess.
		USAGE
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
	n) CALL_MODEL=false ;;
	f) FORCE=true ;;
	i) INPUT="$OPTARG" ;;
	e) EVAL="$OPTARG" ;;
	o) REPORT="$OPTARG" ;;
	c) CACHE="$OPTARG" ;;
	m) MODEL="$OPTARG" ;;
	r) RULES="$OPTARG" ;;
	*)
		echo "not flag -$opt" >&2
		exit 1
		;;
	esac
done
shift $((OPTIND - 1))
# shellcheck disable=SC1091
if [[ -e "$SCRIPT_DIR/include.sh" ]]; then source "$SCRIPT_DIR/include.sh"; fi
source_lib lib-util.sh lib-ai.sh

if ! declare -F ai_ask_json >/dev/null; then
	log_error 1 "lib-ai.sh has no ai_ask_json: it comes with lib PR 181 (set WS_DIR to a lib checkout that has it)"
fi
for tool in yq jq; do
	command -v "$tool" >/dev/null || log_error 1 "$tool is needed: brew install $tool"
done
if [[ -z $INPUT && -z $EVAL ]]; then log_error 1 "give -i a dedupe report CSV or -e a fixture file"; fi
if [[ -n $INPUT && ! -f $INPUT ]]; then log_error 1 "no such file: $INPUT"; fi
if [[ -n $EVAL && ! -f $EVAL ]]; then log_error 1 "no such file: $EVAL"; fi
[[ -n $MODEL ]] || MODEL="$(yq -r '.album_judge.model // "haiku"' "$RULES")"
PROMPT="$(yq -r '.album_judge.prompt' "$RULES")"
if [[ -z $PROMPT || $PROMPT == null ]]; then log_error 1 "album_judge.prompt is missing in $RULES"; fi
mkdir -p "$(dirname "$CACHE")"
[[ -s $CACHE ]] || echo '{}' >"$CACHE"

# norm TEXT: lower case, punctuation to space, no leading "the", single spaces
norm() {
	tr '[:upper:]' '[:lower:]' <<<"$1" | sed -E 's/[^a-z0-9 ]+/ /g; s/^ *the / /; s/ +/ /g; s/^ //; s/ $//'
}

# shares_word A B: true when the two names have a word of 3+ letters or any digit in common
shares_word() {
	local w
	for w in $(norm "$1"); do
		if [[ ${#w} -ge 3 || $w =~ [0-9] ]] && [[ " $(norm "$2") " == *" $w "* ]]; then return 0; fi
	done
	return 1
}

# verdict ARTIST A B: print one TSV line: same<TAB>reason<TAB>source
verdict() {
	local artist="$1" a="$2" b="$3" key cached reply prompt
	if [[ "$(norm "$a")" == "$(norm "$b")" ]]; then
		printf 'true\tsame after case and punctuation\tSAME\n'
		return
	fi
	if ! shares_word "$a" "$b"; then
		printf 'false\tno word in common\tDIFFERENT\n'
		return
	fi
	key="$(norm "$artist")|$(norm "$a")|$(norm "$b")"
	if ! $FORCE; then
		cached="$(jq -r --arg k "$key" '.[$k] // empty | [(.same|tostring), .reason] | @tsv' "$CACHE")"
		if [[ -n $cached ]]; then
			printf '%s\tCACHE\n' "$cached"
			return
		fi
	fi
	if ! $CALL_MODEL; then
		printf 'false\tdry run, no model asked\tUNSURE\n'
		return
	fi
	prompt="${PROMPT//\{artist\}/$artist}"
	prompt="${prompt//\{a\}/$a}"
	prompt="${prompt//\{b\}/$b}"
	if ! reply="$(ai_ask_json "$prompt" "$MODEL" 2>/dev/null </dev/null)" ||
		[[ "$(jq -r '(.same|type)=="boolean" and (.reason|type)=="string"' <<<"$reply" 2>/dev/null)" != "true" ]]; then
		printf 'false\tno usable answer\tUNSURE\n'
		return
	fi
	jq --arg k "$key" --argjson v "$reply" '.[$k] = $v' "$CACHE" >"$CACHE.tmp" && mv "$CACHE.tmp" "$CACHE"
	jq -r '[(.same|tostring), (.reason | gsub("[\t\n]"; " "))] | @tsv' <<<"$reply" | sed 's/$/\tMODEL/'
}

# csv_row FIELD...: one CSV line with quoting
csv_row() { printf '%s\n' "$(printf '"%s",' "${@//\"/\"\"}" | sed 's/,$//')"; }

OUT="$(mktemp)"
trap 'rm -f "$OUT"' EXIT

misses=0
total=0
{
	if [[ -n $EVAL ]]; then
		csv_row artist album other expected same reason source result
		while IFS=$'\t' read -r artist a b expected; do
			[[ -z $artist || $artist == \#* ]] && continue
			IFS=$'\t' read -r same reason source < <(verdict "$artist" "$a" "$b")
			got=different
			[[ $same == true ]] && got=same
			total=$((total + 1))
			result=ok
			if [[ $got != "$expected" ]]; then
				result=MISS
				misses=$((misses + 1))
			fi
			csv_row "$artist" "$a" "$b" "$expected" "$got" "$reason" "$source" "$result"
		done <"$EVAL"
	else
		# --csv-auto-parse=false keeps every field a string: yq would read "A: B" as an object
		ROWS=$(mktemp)
		yq -p csv -o json --csv-auto-parse=false '.' "$INPUT" |
			jq -r '.[] | select(.action == "WARN" and (.note | test("only copy is on \""))) |
				[.artist, .album, (.note | capture("only copy is on \"(?<o>.*)\" \\(id").o)] | @tsv' | sort -u >"$ROWS" ||
			{
				log_error "cannot read $INPUT"
				exit 1
			}
		csv_row artist album other same reason source
		while IFS=$'\t' read -r artist a b; do
			[[ -z $artist ]] && continue
			IFS=$'\t' read -r same reason source < <(verdict "$artist" "$a" "$b")
			total=$((total + 1))
			csv_row "$artist" "$a" "$b" "$same" "$reason" "$source"
		done <"$ROWS"
		rm -f "$ROWS"
	fi
} >"$OUT"
if [[ -n $REPORT ]]; then cp "$OUT" "$REPORT"; else cat "$OUT"; fi
if [[ -n $EVAL ]]; then
	echo "$total pairs, $misses differ from the expected verdict" >&2
	[[ $misses -eq 0 ]] || exit 1
else
	echo "$total album pairs judged" >&2
fi
