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
	grep -q " apply .* 25 5 *$" "$STUB_LOG"
}

# bats test_tags=unit
@test "remove-music-duplicates: -l sets the limit" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only"
	run_script -f -l 7 -o "$T/r.csv"
	grep -q " apply .* 7 5 *$" "$STUB_LOG"
}

# bats test_tags=unit
@test "remove-music-duplicates: -a and -b pass an artist and album filter to osascript" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only"
	run_script -a "Pink Floyd" -b "Wall" -o "$T/r.csv"
	grep -q " 25 5 Pink Floyd Wall$" "$STUB_LOG"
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
	# ids: 3 matched AAC kept; 1 (waiting mp3), 2,7 (uploaded mp3) and 8 (uploaded AAC, same rank but later) deleted; 4 other length; 5 protected; 6 singleton
	# 24 is a waiting AAC (cloud unknown) deleted for matched AAC 25; purchased AAC 26 is protected and never grouped
	# 22 is a ghost (no file, no cloud copy) so it is deleted and the real MP3 23 is kept
	# 20 is an unchecked (greyed-out) AAC so it is never the keeper and MP3 21 is kept
	# 10 cloud-only matched AAC is kept and its local MP3 11 deleted; 12 is .m4p so MP3 13 is kept; 16 is local .m4a (unlocked) so it is kept over MP3 17; 18 is .xyz so MP3 19 is kept
	[[ "$output" == *'"keep":[3,10,13,14,16,19,21,23,25]'* ]]
	[[ "$output" == *'"losers":[1,2,7,8,11,15,17,22,24]'* ]]
}

# bats test_tags=unit
@test "remove-music-duplicates.js: require_local_file keeps the local MP3 over a cloud-only AAC" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only (osascript)"
	command -v yq >/dev/null || skip "yq needed"
	sed 's/require_local_file: false/require_local_file: true/' "$SRC_DIR/remove-music-duplicates.yaml" | yq -o=json >"$T/rules.json"
	run osascript -l JavaScript "$SRC_DIR/remove-music-duplicates.js" selftest "$T/rules.json"
	[ "$status" -eq 0 ]
	[[ "$output" == *'"keep":[3,11,13,15,16,19,21,23,25]'* ]]
	[[ "$output" == *'"losers":[1,2,7,8,17,22,24]'* ]]
}

# bats test_tags=unit
@test "remove-music-duplicates.js: the rules table, not code, decides the keeper" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only (osascript)"
	command -v yq >/dev/null || skip "yq needed"
	# demote matched AAC below the MP3s: id 7 (uploaded MP3, most plays) is kept
	sed 's/rank: 0}/rank: 5}/' "$SRC_DIR/remove-music-duplicates.yaml" | yq -o=json >"$T/rules.json"
	run osascript -l JavaScript "$SRC_DIR/remove-music-duplicates.js" selftest "$T/rules.json"
	[ "$status" -eq 0 ]
	[[ "$output" == *'"losers":[1,2,3,8,10,14,16,22,25]'* ]]
	[[ "$output" == *'"keep":[7,11,13,15,17,19,21,23,24]'* ]]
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
	grep -q " report .* 25 3 *$" "$STUB_LOG"
}

# bats test_tags=unit
@test "remove-music-duplicates.js: spot check samples whole groups, KEEP first" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only (osascript)"
	command -v yq >/dev/null || skip "yq needed"
	yq -o=json "$SRC_DIR/remove-music-duplicates.yaml" >"$T/rules.json"
	run osascript -l JavaScript "$SRC_DIR/remove-music-duplicates.js" selftest "$T/rules.json"
	[ "$status" -eq 0 ]
	[[ "$output" == *'"groups":6'* ]]
	[[ "$output" == *'"spot":5'* ]]
	[[ "$output" == *'"spotKeepsFirst":true'* ]]
}
