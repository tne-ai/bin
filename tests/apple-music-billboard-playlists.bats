#!/usr/bin/env bats
# apple-music-billboard-playlists.bats — flag handling for apple-music-billboard-playlists.sh and the JS selftest.
# Making playlists needs a live Music.app and is not covered here; the wrapper runs with a stub osascript.

bats_require_minimum_version 1.5.0

SRC_DIR="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"

setup() {
	T="$(mktemp -d)"
	mkdir -p "$T/bin"
	# stub osascript: record the arguments, write a tiny CSV to the report path ($6)
	cat >"$T/bin/osascript" <<'STUB'
#!/usr/bin/env bash
echo "$@" >"$STUB_LOG"
printf 'playlist,position\n' >"$6"
echo "${STUB_SUMMARY:-summary line}"
STUB
	chmod +x "$T/bin/osascript"
	export STUB_LOG="$T/osascript.args"
	LIB_DIR="${LIB_DIR:-$SRC_DIR/../lib}"
	[[ -f $LIB_DIR/lib-mac.sh ]] || skip "lib-mac.sh not found (set LIB_DIR)"
	mkdir -p "$T/ws/git" "$T/home" "$T/Lib.musiclibrary"
	cp "$LIB_DIR"/lib-debug.sh "$LIB_DIR"/lib-mac.sh "$LIB_DIR"/lib-util.sh "$T/ws/git/"
}

teardown() { rm -rf "$T"; }

run_script() {
	run env PATH="$T/bin:$PATH" STUB_LOG="$STUB_LOG" STUB_SUMMARY="${STUB_SUMMARY:-summary line}" WS_DIR="$T/ws" HOME="$T/home" MUSIC_LIBRARY="$T/Lib.musiclibrary" bash "$SRC_DIR/apple-music-billboard-playlists.sh" "$@"
}

# bats test_tags=unit
@test "apple-music-billboard-playlists: -h prints usage and says it never deletes" {
	run bash "$SRC_DIR/apple-music-billboard-playlists.sh" -h
	[ "$status" -eq 0 ]
	[[ "$output" == *"usage:"* ]]
	[[ "$output" == *"Never deletes a track"* ]]
}

# bats test_tags=unit
@test "apple-music-billboard-playlists: default is a report, never apply" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only"
	run_script -o "$T/r.csv"
	[ "$status" -eq 0 ]
	grep -q " report " "$STUB_LOG"
	run ! grep -q " apply " "$STUB_LOG"
}

# bats test_tags=unit
@test "apple-music-billboard-playlists: -f applies, and -l and -a reach the script" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only"
	run_script -f -l 3 -a '^chart' -o "$T/r.csv"
	grep -q " apply " "$STUB_LOG"
	grep -q " 3 ^chart " "$STUB_LOG"
}

# bats test_tags=unit
@test "apple-music-billboard-playlists: a non-numeric limit is refused" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only"
	run_script -l many
	[ "$status" -ne 0 ]
}

# bats test_tags=unit
@test "apple-music-billboard-playlists: a failed playlist check exits 1" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only"
	STUB_SUMMARY="VERIFY FAILED x: 1 of 2" run_script -o "$T/r.csv"
	[ "$status" -eq 1 ]
}

# bats test_tags=unit
@test "apple-music-billboard-playlists.js: selftest passes (originals win, best snapshot is atomic)" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only"
	command -v yq >/dev/null || skip "yq not installed"
	yq -o=json "$SRC_DIR/remove-music-duplicates.yaml" >"$T/rules.json"
	run osascript -l JavaScript "$SRC_DIR/apple-music-billboard-playlists.js" selftest "$T/rules.json" "" "" "" "$SRC_DIR"
	[ "$status" -eq 0 ]
	[[ "$output" == *"selftest ok"* ]]
}

# bats test_tags=unit
@test "apple-music-billboard-playlists.js: makes a playlist with make, which Music accepts" {
	# Music rejects userPlaylists.push(UserPlaylist(...)) with "Can't convert types" (-1700); the stubbed
	# tests cannot see that, so it is pinned here. Checked live on 2026-12-28 with a throwaway playlist.
	run bash -c "grep -vE '^[[:space:]]*//' '$SRC_DIR/apple-music-billboard-playlists.js' | grep -E 'userPlaylists\\.push|UserPlaylist\\('"
	[ "$status" -eq 1 ]
	run grep -nE "make\(\{ new: 'playlist'" "$SRC_DIR/apple-music-billboard-playlists.js"
	[ "$status" -eq 0 ]
}

# bats test_tags=unit
@test "apple-music-billboard-playlists: -c reaches the script and a bad mode is refused" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only"
	run_script -f -c prefix -o "$T/r.csv"
	grep -q " prefix\$" "$STUB_LOG"
	run_script -c clobber
	[ "$status" -ne 0 ]
}

# bats test_tags=unit
@test "apple-music-billboard-playlists: without -c the yaml decides, so no mode is passed" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only"
	run_script -f -o "$T/r.csv"
	run ! grep -qE " (skip|prefix|replace)\$" "$STUB_LOG"
	grep -q "^  on_collision: skip" "$SRC_DIR/remove-music-duplicates.yaml"
}

# bats test_tags=unit
@test "apple-music-billboard-playlists.js: reads the collision mode from its seventh argument" {
	[[ "$(uname -s)" == "Darwin" ]] || skip "macOS only"
	command -v yq >/dev/null || skip "yq not installed"
	yq -o=json "$SRC_DIR/remove-music-duplicates.yaml" >"$T/rules.json"
	# the wrapper passes: mode rules csv limit pattern dir collide. A bad mode in that slot must be refused
	# before Music is touched; a good one gets past the check (and stops at the missing report path).
	run osascript -l JavaScript "$SRC_DIR/apple-music-billboard-playlists.js" report "$T/rules.json" "" 5 "" "$SRC_DIR" clobber
	[[ "$output" == *"collision mode must be"* ]]
	run osascript -l JavaScript "$SRC_DIR/apple-music-billboard-playlists.js" report "$T/rules.json" "" 5 "" "$SRC_DIR" prefix
	[[ "$output" == *"report path required"* ]]
}

# bats test_tags=unit
@test "remove-music-duplicates.yaml: playlists.grouping_tag is on, so a Grouping tag marks a chart" {
	command -v yq >/dev/null || skip "yq not installed"
	[ "$(yq '.playlists.grouping_tag' "$SRC_DIR/remove-music-duplicates.yaml")" = "true" ]
}
