#!/usr/bin/env bats
# remove-music-duplicates.bats — flag handling and ranking for remove-music-duplicates.sh / remove-music-duplicates.js.
# The delete path needs a live Music.app and is not covered here; the wrapper is
# tested with a stub osascript, the ranking logic via the JS selftest (macOS only).

bats_require_minimum_version 1.5.0

SRC_DIR="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"

setup() {
	T="$(mktemp -d)"
	mkdir -p "$T/bin"
	# stub osascript: record the arguments, write a tiny CSV to the report path ($6)
	cat >"$T/bin/osascript" <<'STUB'
#!/usr/bin/env bash
echo "$@" >"$STUB_LOG"
printf 'action,id\nKEEP,1\n' >"$6"
echo "summary line"
STUB
	chmod +x "$T/bin/osascript"
	export STUB_LOG="$T/osascript.args"
	# lib-*.sh come from the lib repo: LIB_DIR, else the sibling submodule
	LIB_DIR="${LIB_DIR:-$SRC_DIR/../lib}"
	[[ -f $LIB_DIR/lib-mac.sh ]] || skip "lib-mac.sh not found (set LIB_DIR)"
	mkdir -p "$T/ws/git" "$T/home" "$T/Lib.musiclibrary"
	cp "$LIB_DIR"/lib-debug.sh "$LIB_DIR"/lib-mac.sh "$LIB_DIR"/lib-util.sh "$T/ws/git/"
}

teardown() { rm -rf "$T"; }

run_split() {
	run --separate-stderr env PATH="$T/bin:$PATH" STUB_LOG="$STUB_LOG" WS_DIR="$T/ws" HOME="$T/home" MUSIC_LIBRARY="$T/Lib.musiclibrary" bash "$SRC_DIR/remove-music-duplicates.sh" "$@"
}

run_script() {
	run env PATH="$T/bin:$PATH" STUB_LOG="$STUB_LOG" WS_DIR="$T/ws" HOME="$T/home" MUSIC_LIBRARY="$T/Lib.musiclibrary" bash "$SRC_DIR/remove-music-duplicates.sh" "$@"
}

# bats test_tags=unit
@test "remove-music-duplicates: -h prints usage and the Hydrogenaudio links" {
	run bash "$SRC_DIR/remove-music-duplicates.sh" -h
	[ "$status" -eq 0 ]
	[[ "$output" == *"usage:"* ]]
	[[ "$output" == *"hydrogenaudio.org/index.php/topic,121579"* ]]
}

# bats test_tags=unit
@test "remove-music-duplicates: default is a report (never apply)" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only"
	run_script -o "$T/r.csv"
	[ "$status" -eq 0 ]
	grep -q " report " "$STUB_LOG"
	run ! grep -q " apply " "$STUB_LOG"
}

# bats test_tags=unit
@test "remove-music-duplicates: -n after -f goes back to report" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only"
	run_script -f -n -o "$T/r.csv"
	grep -q " report " "$STUB_LOG"
}

# bats test_tags=unit
@test "remove-music-duplicates: -f applies with the default limit of 25" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only"
	run_script -f -o "$T/r.csv"
	[ "$status" -eq 0 ]
	grep -q " apply .* 25 5 .*remove-music-duplicates-unmatched[^ ]* [01]$" "$STUB_LOG"
}

# bats test_tags=unit
@test "remove-music-duplicates: -l sets the limit" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only"
	run_script -f -l 7 -o "$T/r.csv"
	grep -q " apply .* 7 5 .*remove-music-duplicates-unmatched[^ ]* [01]$" "$STUB_LOG"
}

# bats test_tags=unit
@test "remove-music-duplicates: -a and -b pass an artist and album filter to osascript" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only"
	run_script -a "Pink Floyd" -b "Wall" -o "$T/r.csv"
	grep -q " 25 5 Pink Floyd Wall .*remove-music-duplicates-unmatched[^ ]* [01]$" "$STUB_LOG"
}

# bats test_tags=unit
@test "remove-music-duplicates: -f backs up the library before applying" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only"
	run_script -f -o "$T/r.csv"
	[ "$status" -eq 0 ]
	ls "$T/home/Music/backups/"*.musiclibrary
}

# bats test_tags=unit
@test "remove-music-duplicates: no backup, no delete when the library is missing" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only"
	rmdir "$T/Lib.musiclibrary"
	run_script -f -o "$T/r.csv"
	[ "$status" -ne 0 ]
	[ ! -e "$STUB_LOG" ]
}

# bats test_tags=unit
@test "remove-music-duplicates: non-numeric limit is rejected before osascript runs" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only"
	run_script -f -l abc
	[ "$status" -ne 0 ]
	[[ "$output" == *"whole numbers"* ]]
	[ ! -e "$STUB_LOG" ]
}

# bats test_tags=unit
@test "remove-music-duplicates.js: keeps matched AAC, then uploaded MP3, then other MP3; skips protected and singletons" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only (osascript)"
	command -v yq >/dev/null || skip "yq needed"
	yq -o=json "$SRC_DIR/remove-music-duplicates.yaml" >"$T/rules.json"
	run osascript -l JavaScript "$SRC_DIR/remove-music-duplicates.js" selftest "$T/rules.json"
	[ "$status" -eq 0 ]
	# ids: 3 matched AAC kept; 1 (local-only mp3), 2,7 (uploaded mp3) and 8 (uploaded AAC, same rank but later) deleted; 4 other length; 5 protected; 6 singleton
	# 24 is a local-only AAC (cloud unknown) deleted for matched AAC 25; purchased AAC 26 (local .m4a) is an owned AAC that is deduplicated with matched 27 like any other
	# 22 is a ghost (no file, no cloud copy) so it is deleted and the real MP3 23 is kept
	# 20 is an unchecked (greyed-out) AAC so it is never the keeper and MP3 21 is kept
	# 10 cloud-only matched AAC is kept and its local MP3 11 deleted; 12 is .m4p so MP3 13 is kept; 16 is local .m4a (unlocked) so it is kept over MP3 17; 18 is .xyz so MP3 19 is kept
	# 39 matched AAC 256 beats MP3 384 (Apple's own 256 kbps copy, never compared by bit rate); 41 uploaded AAC 256 (366 as MP3) loses to MP3 384 (42)
	# 43 is a purchased local .m4a (owned, unlocked) and beats MP3 44; 45 (cloud-only) and 47 (.m4p locked) cannot be kept, so the MP3 is kept and they are left alone
	# 34 is a 128 kbps uploaded AAC (183 as MP3) so the 320 kbps MP3 35 is kept; 36 is a 192 kbps AAC (274 as MP3) so it beats the 256 kbps MP3 37
	# 30 is HLS media (protected, never grouped), 32 is AIFF (owned lossless, beats MP3 33; 49 beats the matched AAC 50), 38 matches no rule
	[[ "$output" == *'"keep":[3,10,13,14,16,19,21,23,25,26,32,35,36,39,42,43,46,48,49,61,72,74,81,83,92,100]'* ]]
	[[ "$output" == *'"losers":[1,2,5,7,8,11,15,17,22,24,27,33,34,37,40,41,44,50,60,70,71,73,75,80,82,91,101]'* ]]
}

# bats test_tags=unit
@test "remove-music-duplicates.js: a track no rule matches is UNMATCHED and never grouped" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only (osascript)"
	command -v yq >/dev/null || skip "yq needed"
	yq -o=json "$SRC_DIR/remove-music-duplicates.yaml" >"$T/rules.json"
	run osascript -l JavaScript "$SRC_DIR/remove-music-duplicates.js" selftest "$T/rules.json"
	[ "$status" -eq 0 ]
	[[ "$output" == *'"unmatched":[["UNMATCHED","UNMATCHED","no rule matches this kind and cloud status","Mystery audio","matched",1]]'* ]]
}

# bats test_tags=unit
@test "remove-music-duplicates.js: an unresolved entry goes only when an identical playable track exists" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only (osascript)"
	command -v yq >/dev/null || skip "yq needed"
	yq -o=json "$SRC_DIR/remove-music-duplicates.yaml" >"$T/rules.json"
	run osascript -l JavaScript "$SRC_DIR/remove-music-duplicates.js" selftest "$T/rules.json"
	[ "$status" -eq 0 ]
	# 60, 70, 71 and 73 have an identical playable track (61, 72, 74) and no file of their own: deleted
	# 62 has no identical track; 63 only a greyed-out one; 65 has a file; 67 has no name; 68 only a copy on another album: warned, kept
	[[ "$output" == *'"warns":[62,63,65,67,68]'* ]]
	[[ "$output" == *'60,70,71,73,75,80,82,91,101]'* ]]
}

# bats test_tags=unit
@test "remove-music-duplicates.js: a no-longer-available entry goes only when the same song plays on the same album" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only (osascript)"
	command -v yq >/dev/null || skip "yq needed"
	yq -o=json "$SRC_DIR/remove-music-duplicates.yaml" >"$T/rules.json"
	run osascript -l JavaScript "$SRC_DIR/remove-music-duplicates.js" selftest "$T/rules.json"
	[ "$status" -eq 0 ]
	# 80 has a playable copy (81) on its album, 82 on "Record" for "The Record" (a leading "The" is ignored), 91 a subscription copy (92): deleted
	# 84 has a copy only on another album: WARN. 86 has none; 87 and 88 only each other; 89 only a greyed-out copy: GONE. 93 has a file: WARN. All kept.
	[[ "$output" == *'"dead":{"deleted":3,"other":1,"gone":4}'* ]]
	[[ "$output" == *',80,82,91,101]'* ]]
}

# bats test_tags=unit
@test "remove-music-duplicates.js: without delete_if_covered a no-longer-available entry is protected" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only (osascript)"
	command -v yq >/dev/null || skip "yq needed"
	sed 's/delete_if_covered: true, //' "$SRC_DIR/remove-music-duplicates.yaml" | yq -o=json >"$T/rules.json"
	run osascript -l JavaScript "$SRC_DIR/remove-music-duplicates.js" selftest "$T/rules.json"
	[ "$status" -eq 0 ]
	[[ "$output" == *'"dead":{"deleted":0,"other":0,"gone":0}'* ]]
	[[ "$output" != *'80,'* ]]
}

# bats test_tags=unit
@test "remove-music-duplicates.js: without delete_if_identical an unresolved entry is protected" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only (osascript)"
	command -v yq >/dev/null || skip "yq needed"
	sed 's/delete_if_identical: true, //' "$SRC_DIR/remove-music-duplicates.yaml" | yq -o=json >"$T/rules.json"
	run osascript -l JavaScript "$SRC_DIR/remove-music-duplicates.js" selftest "$T/rules.json"
	[ "$status" -eq 0 ]
	[[ "$output" == *'"warns":[]'* ]]
	[[ "$output" != *'60,'* ]]
}

# bats test_tags=unit
@test "remove-music-duplicates.js: require_local_file keeps the local MP3 over a cloud-only AAC" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only (osascript)"
	command -v yq >/dev/null || skip "yq needed"
	sed 's/require_local_file: false/require_local_file: true/' "$SRC_DIR/remove-music-duplicates.yaml" | yq -o=json >"$T/rules.json"
	run osascript -l JavaScript "$SRC_DIR/remove-music-duplicates.js" selftest "$T/rules.json"
	[ "$status" -eq 0 ]
	[[ "$output" == *'"keep":[3,11,13,15,16,19,21,23,25,26,32,35,36,39,42,43,46,48,49,61,72,74,81,83,92,100]'* ]]
	[[ "$output" == *'"losers":[1,2,5,7,8,17,22,24,27,33,34,37,40,41,44,60,70,71,73,75,80,82,91,101]'* ]]
}

# bats test_tags=unit
@test "remove-music-duplicates.js: the rules table, not code, decides the keeper" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only (osascript)"
	command -v yq >/dev/null || skip "yq needed"
	# demote matched AAC below uploaded AAC and local-only AAC: 8 (uploaded AAC) beats 3, and 24 (local-only AAC) beats 25
	sed 's/\(name: matched-aac.*\)rank: 0}/\1rank: 5}/' "$SRC_DIR/remove-music-duplicates.yaml" | yq -o=json >"$T/rules.json"
	run osascript -l JavaScript "$SRC_DIR/remove-music-duplicates.js" selftest "$T/rules.json"
	[ "$status" -eq 0 ]
	[[ "$output" == *'"keep":[5,10,13,14,16,19,21,23,24,26,32,35,36,39,42,43,46,48,49,61,72,74,81,83,92,100]'* ]]
	[[ "$output" == *'"losers":[1,2,3,7,8,11,15,17,22,25,27,33,34,37,40,41,44,50,60,70,71,73,75,80,82,91,101]'* ]]
}

# bats test_tags=unit
@test "remove-music-duplicates: a missing rules table fails before osascript runs" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only"
	run_script -r "$T/none.yaml"
	[ "$status" -ne 0 ]
	[ ! -e "$STUB_LOG" ]
}

# bats test_tags=unit
@test "remove-music-duplicates: the wrapper passes a JSON rules file to osascript" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only"
	command -v yq >/dev/null || skip "yq needed"
	run_script -o "$T/r.csv"
	grep -q "remove-music-duplicates-rules" "$STUB_LOG"
}

# bats test_tags=unit
@test "remove-music-duplicates: dry run puts only the CSV on stdout, the summary on stderr" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only"
	run_split
	[ "$status" -eq 0 ]
	[[ "$output" == *"KEEP,1"* ]]
	[[ "$output" != *"summary line"* ]]
	[[ "$stderr" == *"summary line"* ]]
}

# bats test_tags=unit
@test "remove-music-duplicates: -o writes the CSV to a file and leaves stdout empty" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only"
	run_split -o "$T/r.csv"
	[ "$status" -eq 0 ]
	[ -z "$output" ]
	grep -q "KEEP,1" "$T/r.csv"
}

# bats test_tags=unit
@test "remove-music-duplicates: -s sets the spot check size" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only"
	run_script -s 3
	grep -q " report .* 25 3 .*remove-music-duplicates-unmatched[^ ]* [01]$" "$STUB_LOG"
}

# bats test_tags=unit
@test "remove-music-duplicates.js: spot check samples whole groups, KEEP first" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only (osascript)"
	command -v yq >/dev/null || skip "yq needed"
	yq -o=json "$SRC_DIR/remove-music-duplicates.yaml" >"$T/rules.json"
	run osascript -l JavaScript "$SRC_DIR/remove-music-duplicates.js" selftest "$T/rules.json"
	[ "$status" -eq 0 ]
	[[ "$output" == *'"groups":22'* ]]
	[[ "$output" == *'"ghosts":[22]'* ]]
	[[ "$output" == *'"spot":5'* ]]
	[[ "$output" == *'"spotKeepsFirst":true'* ]]
}

# bats test_tags=unit
@test "remove-music-duplicates: -k runs the kinds report, not a dedupe" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only"
	run_script -k -o "$T/k.csv"
	[ "$status" -eq 0 ]
	grep -q " kinds " "$STUB_LOG"
}

# bats test_tags=unit
@test "remove-music-duplicates: an UNMATCHED kind is skipped, asked about, and does not exit" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only"
	cat >"$T/bin/osascript" <<'STUB'
#!/usr/bin/env bash
printf 'action,id\n' >"$6"
printf 'Odd audio (x)\tmatched\t3\n' >"${11}"
echo "3 UNMATCHED tracks (skipped)"
STUB
	cp "$SRC_DIR/remove-music-duplicates.yaml" "$T/rules.yaml"
	run bash -c 'printf "s\n" | env PATH="$1/bin:$PATH" WS_DIR="$1/ws" HOME="$1/home" bash "$2/remove-music-duplicates.sh" -r "$1/rules.yaml" -o "$1/r.csv"' _ "$T" "$SRC_DIR"
	[ "$status" -eq 0 ]
	[[ "$output" == *'No rule matches kind "Odd audio (x)"'* ]]
	run diff "$T/rules.yaml" "$SRC_DIR/remove-music-duplicates.yaml"
	[ "$status" -eq 0 ]
	run bash -c 'printf "p\n" | env PATH="$1/bin:$PATH" WS_DIR="$1/ws" HOME="$1/home" bash "$2/remove-music-duplicates.sh" -r "$1/rules.yaml" -o "$1/r.csv"' _ "$T" "$SRC_DIR"
	[ "$status" -eq 0 ]
	run yq '.rules[-1] | .kind + " " + .cloud + " " + (.protect | tostring)' "$T/rules.yaml"
	[ "$output" = '^Odd audio \(x\)$ ^matched$ true' ]
	run bash -c 'printf "4\n" | env PATH="$1/bin:$PATH" WS_DIR="$1/ws" HOME="$1/home" bash "$2/remove-music-duplicates.sh" -r "$1/rules.yaml" -o "$1/r.csv"' _ "$T" "$SRC_DIR"
	run yq '.rules[-1] | .rank' "$T/rules.yaml"
	[ "$output" = "4" ]
}

# bats test_tags=unit
@test "remove-music-duplicates: no unmatched kinds means no prompt" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only"
	cat >"$T/bin/osascript" <<'STUB'
#!/usr/bin/env bash
printf 'action,id\n' >"$6"
: >"${11}"
echo "0 tracks scanned"
STUB
	run bash -c 'sleep 30 | env PATH="$1/bin:$PATH" WS_DIR="$1/ws" HOME="$1/home" timeout 20 bash "$2/remove-music-duplicates.sh" -o "$1/r.csv"' _ "$T" "$SRC_DIR"
	[ "$status" -eq 0 ]
	[[ "$output" != *"No rule matches"* ]]
}

# bats test_tags=unit
@test "remove-music-duplicates: -f checks the library afterwards, -V skips the check" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only"
	run_script -f -o "$T/r.csv"
	[ "$status" -eq 0 ]
	grep -q " apply .* 1$" "$STUB_LOG"
	run_script -f -V -o "$T/r.csv"
	[ "$status" -eq 0 ]
	grep -q " apply .* 0$" "$STUB_LOG"
}

# bats test_tags=unit
@test "remove-music-duplicates: a failed post-delete check exits 1" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only"
	cat >"$T/bin/osascript" <<'STUB'
#!/usr/bin/env bash
printf 'action,id\n' >"$6"
: >"${11}"
echo "VERIFY FAILED: 10 tracks, 0 duplicate groups, 0 still marked DELETE (expected at most 0), 0 of 1 keepers present; missing ids 7"
STUB
	run_script -f -o "$T/r.csv"
	[ "$status" -eq 1 ]
	[[ "$output" == *"post-delete check failed"* ]]
}

# bats test_tags=unit
@test "remove-music-duplicates.js: a single or EP is the same album as its album, album_suffix sets the pattern" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only (osascript)"
	command -v yq >/dev/null || skip "yq needed"
	yq -o=json "$SRC_DIR/remove-music-duplicates.yaml" >"$T/rules.json"
	run osascript -l JavaScript "$SRC_DIR/remove-music-duplicates.js" selftest "$T/rules.json"
	[ "$status" -eq 0 ]
	# 100 is "Zed - Single" and the keeper, 101 is "Zed" and goes, 102 is "Zed Live" and stays
	[[ "$output" == *',92,100]'* ]]
	[[ "$output" == *',91,101]'* ]]
	[[ "$output" != *'102'* ]]
	yq -o=json '.album_suffix = "never-matches-anything"' "$SRC_DIR/remove-music-duplicates.yaml" >"$T/rules2.json"
	run osascript -l JavaScript "$SRC_DIR/remove-music-duplicates.js" selftest "$T/rules2.json"
	[ "$status" -eq 0 ]
	[[ "$output" != *'101'* ]]
}

# bats test_tags=unit
@test "remove-music-duplicates.js: a keeper that is no longer usable is skipped and the run goes on; a failed delete stops it" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only (osascript)"
	command -v yq >/dev/null || skip "yq needed"
	yq -o=json "$SRC_DIR/remove-music-duplicates.yaml" >"$T/rules.json"
	run osascript -l JavaScript "$SRC_DIR/remove-music-duplicates.js" selftest "$T/rules.json"
	[ "$status" -eq 0 ]
	# 20's keeper became a subscription track: 20 is skipped, 10 and 30 are deleted
	[[ "$output" == *'"skipGoesOn":{"done":2,"skipped":1,"statuses":["deleted","skipped","deleted"]}'* ]]
	# with a limit of 2 the skipped row does not use one up: 10 and 30 go, 40 is left for the next run
	[[ "$output" == *'"limitCountsDeletes":{"done":2,"skipped":1,"statuses":["deleted","skipped","deleted"]}'* ]]
	# a delete that does not take effect stops the run at once: 40 is never tried
	[[ "$output" == *'"failureStops":{"done":1,"skipped":0,"statuses":["deleted","failed"]}'* ]]
}
