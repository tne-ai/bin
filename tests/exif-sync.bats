#!/usr/bin/env bats
# exif-copy-from-raw.bats — copy EXIF/GPS/dates from a RAW to its darktable export.
# A stub exiftool on PATH stands in for the real one, so no images are needed.
#   FAKE_GPS  space separated basenames that report a GPSLatitude
#   FAKE_DATE space separated basenames that report a DateTimeOriginal
#   FAKE_LOG  file the stub appends every copy command to

bats_require_minimum_version 1.5.0

SRC_DIR="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
SCRIPT="$SRC_DIR/exif-copy-from-raw.sh"

setup() {
	WORK="$(mktemp -d)"
	STUB="$WORK/stub"
	mkdir -p "$STUB" "$WORK/pics/darktable_exported"
	export FAKE_LOG="$WORK/log"
	: >"$FAKE_LOG"
	cat >"$STUB/exiftool" <<-'EOF'
		#!/usr/bin/env bash
		file="${@: -1}"
		name="$(basename "$file")"
		case " $* " in
		*" -s3 "*)
			case " $* " in
			*GPSLatitude*) for n in ${FAKE_GPS:-}; do [[ $n == "$name" ]] && echo "1.5"; done ;;
			*DateTimeOriginal*) for n in ${FAKE_DATE:-}; do [[ $n == "$name" ]] && echo "2026:12:12 18:01:23"; done ;;
			esac
			;;
		*) echo "$*" >>"$FAKE_LOG" ;;
		esac
		exit 0
	EOF
	chmod +x "$STUB/exiftool"
	export PATH="$STUB:$PATH"
}

teardown() {
	rm -rf "$WORK"
}

@test "help exits 0 and shows usage" {
	run "$SCRIPT" -h
	[ "$status" -eq 0 ]
	[[ "$output" == *"usage: exif-copy-from-raw.sh"* ]]
}

@test "missing exiftool fails with an install hint" {
	# a PATH with the basics but no exiftool
	run env PATH="/usr/bin:/bin" "$SCRIPT" "$WORK/pics"
	[ "$status" -eq 1 ]
	[[ "$output" == *"brew install exiftool"* ]]
}

@test "export is matched to the RAW in the same folder" {
	touch "$WORK/pics/a.ARW" "$WORK/pics/a.heic"
	FAKE_GPS="a.ARW a.heic" run "$SCRIPT" "$WORK/pics"
	[ "$status" -eq 0 ]
	[[ "$output" == *"copied: 1"* ]]
	grep -q "tagsfromfile $WORK/pics/a.ARW" "$FAKE_LOG"
}

@test "RAW is found in the parent of darktable_exported" {
	touch "$WORK/pics/b.arw" "$WORK/pics/darktable_exported/b.heic"
	FAKE_GPS="b.arw b.ARW b.heic" run "$SCRIPT" "$WORK/pics"
	[ "$status" -eq 0 ]
	[[ "$output" == *"copied: 1"* ]]
	grep -qi "tagsfromfile $WORK/pics/b.arw" "$FAKE_LOG"
}

@test "dry run changes nothing" {
	touch "$WORK/pics/c.ARW" "$WORK/pics/c.heic"
	FAKE_GPS="c.ARW c.heic" run "$SCRIPT" -n "$WORK/pics"
	[ "$status" -eq 0 ]
	[[ "$output" == *"copied: 0"* ]]
	[ ! -s "$FAKE_LOG" ]
}

@test "export that already has a date and GPS is skipped unless forced" {
	touch "$WORK/pics/d.ARW" "$WORK/pics/d.heic"
	export FAKE_GPS="d.ARW d.heic" FAKE_DATE="d.heic"
	run "$SCRIPT" "$WORK/pics"
	[[ "$output" == *"skipped: 1"* ]]
	[ ! -s "$FAKE_LOG" ]
	run "$SCRIPT" -f "$WORK/pics"
	[[ "$output" == *"copied: 1"* ]]
}

@test "-o overwrites in place and default keeps the backups" {
	touch "$WORK/pics/e.ARW" "$WORK/pics/e.heic"
	export FAKE_GPS="e.ARW e.heic"
	run "$SCRIPT" "$WORK/pics"
	run ! grep -q overwrite_original "$FAKE_LOG"
	run "$SCRIPT" -o "$WORK/pics"
	grep -q overwrite_original "$FAKE_LOG"
}

@test "export with no RAW is reported as NO-RAW" {
	touch "$WORK/pics/f.heic"
	run "$SCRIPT" "$WORK/pics"
	[[ "$output" == *"NO-RAW: 1"* ]]
}

@test "missing GPS is reported and exits 2" {
	touch "$WORK/pics/g.ARW" "$WORK/pics/g.heic"
	run "$SCRIPT" "$WORK/pics"
	[ "$status" -eq 2 ]
	[[ "$output" == *"RAW-NO-GPS: 1"* ]]
}

@test "GPS lost on the export is reported as EXPORT-NO-GPS" {
	touch "$WORK/pics/h.ARW" "$WORK/pics/h.heic"
	FAKE_GPS="h.ARW" run "$SCRIPT" "$WORK/pics"
	[ "$status" -eq 2 ]
	[[ "$output" == *"EXPORT-NO-GPS: 1"* ]]
}
