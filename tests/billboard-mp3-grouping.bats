#!/usr/bin/env bats
# billboard-mp3-grouping.bats — billboard-mp3-grouping.py on small fake MP3s and a real M4A (tags and audio bytes only).
# No network (-N) and no Music.app: the lookup and the refresh need the real services.

bats_require_minimum_version 1.5.0

SRC_DIR="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
SCRIPT="$SRC_DIR/billboard-mp3-grouping.py"

read_tag() { uv run --with mutagen python -c 'import sys;from mutagen.id3 import ID3;t=ID3(sys.argv[1]);print(*[str(t[k]) if k in t else "-" for k in ("GRP1","TALB","TIT1")],sep="|")' "$1"; }
tail128() { tail -c 128 "$1" | shasum | cut -d' ' -f1; }

setup() {
	command -v uv >/dev/null || skip "uv not installed"
	T="$(mktemp -d)"
	mkdir -p "$T/mp3/Billboard 100 2012" "$T/mp3/Other"
	# make_mp3 FILE ALBUM TITLE ARTIST [GROUPING]: ID3v2.3 tag, fake audio, ID3v1 tag with its own album text
	cat >"$T/make.py" <<'PY'
# /// script
# dependencies = ["mutagen"]
# ///
import sys
from mutagen.id3 import ID3, TALB, TIT1, TIT2, TPE1, GRP1
path, album, title, artist = sys.argv[1:5]
open(path, "wb").write(b"\xff\xfb\x90\x00" + b"\x00" * 600)
t = ID3()
t.add(TALB(encoding=0, text=[album])); t.add(TIT2(encoding=0, text=[title])); t.add(TPE1(encoding=0, text=[artist]))
t.add(TIT1(encoding=0, text=["ripper stamp"]))
if len(sys.argv) > 5: t.add(GRP1(encoding=0, text=[sys.argv[5]]))
t.save(path, v1=0, v2_version=3)
v1 = b"TAG" + b"Old v1 title".ljust(30, b"\0") + b"Old v1 artist".ljust(30, b"\0") + b"Old v1 album".ljust(30, b"\0") + b"2012" + b"\0" * 31
open(path, "ab").write(v1[:128].ljust(128, b"\0"))
PY
	uv run --script "$T/make.py" "$T/mp3/Billboard 100 2012/a.mp3" "Billboard 100 2012" "Call Me Maybe" "Carly Rae Jepsen" </dev/null
	uv run --script "$T/make.py" "$T/mp3/Billboard 100 2012/b.mp3" "Billboard 100 2012" "Unknown Song" "Nobody" </dev/null
	uv run --script "$T/make.py" "$T/mp3/Other/c.mp3" "Kiss" "Call Me Maybe" "Carly Rae Jepsen" </dev/null
	cp "$T/mp3/Billboard 100 2012/a.mp3" "$T/mp3/Billboard 100 2012/._a.mp3"
	printf '"playlist","position","name","artist","snapshot_id","action","atomic_id","atomic_album"\n"Billboard 100 2012","1","Call Me Maybe","Carly Rae Jepsen","1","ORIGINAL","2","Kiss"\n' >"$T/lib.csv"
	A="$T/mp3/Billboard 100 2012/a.mp3"
}

teardown() { rm -rf "$T"; }

run_tag() { run env -u MUSIC_ROOT HOME="$T" "$SCRIPT" -N -c "$T/cache.json" "$@" </dev/null; }

@test "billboard-mp3-grouping: -h lists the standard flags" {
	run "$SCRIPT" -h </dev/null
	[ "$status" -eq 0 ]
	for f in -d -v -n -f -L -R; do [[ $output == *"$f"* ]]; done
}

@test "billboard-mp3-grouping: with no folder and no MUSIC_ROOT it defaults to ~/Music and names MUSIC_ROOT when that is missing" {
	run env -u MUSIC_ROOT HOME="$T" "$SCRIPT" </dev/null
	[ "$status" -ne 0 ]
	[[ $output == *"$T/Music"* ]]
	[[ $output == *MUSIC_ROOT* ]]
}

@test "billboard-mp3-grouping: a missing folder is an error, nothing is created" {
	run_tag "$T/nope"
	[ "$status" -ne 0 ]
	[[ $output == *"not a folder"* ]]
}

@test "billboard-mp3-grouping: a dry run reports the plan and leaves every file unchanged" {
	before="$(shasum "$T"/mp3/*/*.mp3 | shasum)"
	run_tag -L "$T/lib.csv" -o "$T/out.csv" "$T/mp3"
	[ "$status" -eq 0 ]
	[[ $output == *"3 MP3/M4A files"* ]]
	[ "$(shasum "$T"/mp3/*/*.mp3 | shasum)" = "$before" ]
	grep -q 'Call Me Maybe.*Billboard 100 2012,Kiss,LIBRARY,PLAN' "$T/out.csv"
	grep -q 'Unknown Song.*Billboard 100 2012,,UNKNOWN,PLAN' "$T/out.csv"
	run -1 grep -q 'Other/c.mp3' "$T/out.csv"
	run -1 grep -q '\._a.mp3' "$T/out.csv"
}

@test "billboard-mp3-grouping: -f sets Grouping and Album, keeps TIT1 and the ID3v1 tag byte for byte" {
	v1="$(tail128 "$A")"
	run_tag -f -L "$T/lib.csv" -b "$T/bak" -o "$T/out.csv" "$T/mp3"
	[ "$status" -eq 0 ]
	[ "$(read_tag "$A")" = "Billboard 100 2012|Kiss|ripper stamp" ]
	[ "$(tail128 "$A")" = "$v1" ]
	# an unknown album still gets its Grouping and keeps its Album
	[ "$(read_tag "$T/mp3/Billboard 100 2012/b.mp3")" = "Billboard 100 2012|Billboard 100 2012|ripper stamp" ]
	[ "$(read_tag "$T/mp3/Other/c.mp3")" = "-|Kiss|ripper stamp" ]
	[ -f "$T/bak/Billboard 100 2012/a.mp3.id3v2" ]
	[ -f "$T/bak/Billboard 100 2012/a.mp3.id3v1" ]
}

@test "billboard-mp3-grouping: a second run finds the finished file DONE and changes nothing" {
	run_tag -f -L "$T/lib.csv" -b "$T/bak" -o "$T/out.csv" "$T/mp3"
	sum="$(shasum "$A")"
	run_tag -f -L "$T/lib.csv" -b "$T/bak2" -o "$T/out2.csv" "$T/mp3"
	[ "$status" -eq 0 ]
	[ "$(shasum "$A")" = "$sum" ]
	grep -q 'Unknown Song.*DONE' "$T/out2.csv"
}

@test "billboard-mp3-grouping: -l limits how many files one -f run changes" {
	run_tag -f -l 1 -L "$T/lib.csv" -b "$T/bak" -o "$T/out.csv" "$T/mp3"
	[ "$(grep -c ',WRITTEN$' "$T/out.csv")" -eq 1 ]
	[ "$(grep -c ',PLAN$' "$T/out.csv")" -eq 1 ]
}

@test "billboard-mp3-grouping: -R puts the old tags back byte for byte" {
	before="$(shasum "$A")"
	run_tag -f -L "$T/lib.csv" -b "$T/bak" -o "$T/out.csv" "$T/mp3"
	[ "$(shasum "$A")" != "$before" ]
	run_tag -R "$T/bak" "$T/mp3"
	[ "$status" -eq 0 ]
	[ "$(shasum "$A")" = "$before" ]
}

# a chart folder whose files already hold the real album: only Grouping is missing
make_real() {
	mkdir -p "$T/mp3/Billboard 100 2023"
	uv run --script "$T/make.py" "$T/mp3/Billboard 100 2023/r.mp3" "Real Album" "Last Night" "Morgan Wallen" </dev/null
	R="$T/mp3/Billboard 100 2023/r.mp3"
}

@test "billboard-mp3-grouping: a real-album file in a chart folder gets the folder name as Grouping, Album untouched" {
	make_real
	run_tag -f -L "$T/lib.csv" -b "$T/bak" -o "$T/out.csv" "$T/mp3"
	[ "$status" -eq 0 ]
	[ "$(read_tag "$R")" = "Billboard 100 2023|Real Album|ripper stamp" ]
	grep -q 'Last Night.*Real Album,Billboard 100 2023,,FOLDER,WRITTEN' "$T/out.csv"
	run_tag -f -L "$T/lib.csv" -b "$T/bak2" -o "$T/out2.csv" "$T/mp3"
	grep -q 'Last Night.*FOLDER,DONE' "$T/out2.csv"
}

@test "billboard-mp3-grouping: -g sets the Grouping text, {folder} and {album} are filled in" {
	make_real
	run_tag -f -g "Hot 100 {folder}" -L "$T/lib.csv" -b "$T/bak" -o "$T/out.csv" "$T/mp3"
	[ "$(read_tag "$R")" = "Hot 100 Billboard 100 2023|Real Album|ripper stamp" ]
	[ "$(read_tag "$A")" = "Hot 100 Billboard 100 2012|Kiss|ripper stamp" ]
}

@test "billboard-mp3-grouping: the default Grouping text comes from playlists.grouping in the rules table" {
	grep -q '^  grouping: "{folder}"' "$SRC_DIR/remove-music-duplicates.yaml"
	run "$SCRIPT" -h </dev/null
	[[ $output == *playlists.grouping* ]]
}

@test "billboard-mp3-grouping: a real-album file outside a chart folder is left alone" {
	make_real
	run_tag -f -L "$T/lib.csv" -b "$T/bak" -o "$T/out.csv" "$T/mp3"
	[ "$(read_tag "$T/mp3/Other/c.mp3")" = "-|Kiss|ripper stamp" ]
}

@test "billboard-mp3-grouping: an unreadable file is reported and the run goes on" {
	chmod 000 "$T/mp3/Other/c.mp3"
	run_tag -v -L "$T/lib.csv" -o "$T/out.csv" "$T/mp3"
	chmod 644 "$T/mp3/Other/c.mp3"
	[ "$status" -eq 0 ]
	grep -q 'c.mp3.*UNREADABLE' "$T/out.csv"
	grep -q 'Call Me Maybe.*PLAN' "$T/out.csv"
}

# make_m4a FILE: a one-second AAC file whose Album is the chart name
make_m4a() {
	mkdir -p "$(dirname "$1")"
	ffmpeg -loglevel error -f lavfi -i sine=d=1 -c:a aac -metadata title="Uptown Funk" -metadata artist="Mark Ronson" -metadata album="Billboard 100 2015" "$1" </dev/null
}
read_m4a() { uv run --with mutagen python -c 'import sys;from mutagen.mp4 import MP4;t=MP4(sys.argv[1]).tags;print(*[str(t[k][0]) if k in t else "-" for k in ("\xa9grp","\xa9alb")],sep="|")' "$1"; }

@test "billboard-mp3-grouping: an M4A file gets Grouping, is checked, and -R puts its old tags back" {
	command -v ffmpeg >/dev/null || skip "ffmpeg not installed"
	M="$T/m4a/Billboard 100 2015/01 Uptown Funk.m4a"
	make_m4a "$M"
	run_tag -o "$T/dry.csv" "$T/m4a"
	[[ "$(read_m4a "$M")" == "-|Billboard 100 2015" ]]
	run_tag -f -b "$T/bak" -o "$T/out.csv" "$T/m4a"
	[ "$status" -eq 0 ]
	[[ "$output" == *"WRITTEN 1"* ]]
	[[ "$(read_m4a "$M")" == "Billboard 100 2015|Billboard 100 2015" ]]
	run_tag -R "$T/bak" "$T/m4a"
	[[ "$(read_m4a "$M")" == "-|Billboard 100 2015" ]]
}

@test "billboard-mp3-grouping: any round number after Billboard is a chart, -z narrows it" {
	C="$T/mp3/Other/c.mp3"
	mkdir -p "$T/sz/Billboard 40 2013-02-03" "$T/sz/Billboard 200 2020" "$T/sz/Billboard 123 2021" "$T/sz/Billboard Top 40 2014"
	cp "$C" "$T/sz/Billboard 40 2013-02-03/d.mp3"
	cp "$C" "$T/sz/Billboard 200 2020/e.mp3"
	cp "$C" "$T/sz/Billboard 123 2021/g.mp3"
	cp "$C" "$T/sz/Billboard Top 40 2014/f.mp3"
	run_tag -v -o "$T/s1.csv" "$T/sz"
	[[ "$output" == *"PLAN 2"* && "$output" == *"SKIP 2"* ]]
	run_tag -z '40|100' -o "$T/s2.csv" "$T/sz"
	[[ "$output" == *"PLAN 1"* && "$output" == *"SKIP 3"* ]]
}

@test "billboard-mp3-grouping: the lookup matches the lead artist and tries swapped title and artist" {
	run uv run --with mutagen --with pyyaml python - "$SCRIPT" <<'PY'
import importlib.util, sys
spec = importlib.util.spec_from_file_location("bmg", sys.argv[1])
m = importlib.util.module_from_spec(spec); sys.modules["bmg"] = m; spec.loader.exec_module(m)
assert m.lead_artist("Flo Rida Featuring Wynter") == "Flo Rida"
assert m.lead_artist("Maroon 5 & Cardi B") == "Maroon 5"
assert m.lead_artist("Pooh Shiesty, Lil Durk") == "Pooh Shiesty"
assert m.lead_artist("Nat King Cole/Ralph Carmichael") == "Nat King Cole"
assert m.lead_artist("Lil Wayne") == "Lil Wayne"
songs = [
    {"trackName": "Sugar (feat. Wynter)", "artistName": "Flo Rida", "collectionName": "Mail on Sunday", "releaseDate": "2008-01-01"},
    {"trackName": "Guap", "artistName": "Big Sean", "collectionName": "Hall of Fame", "releaseDate": "2013-01-01"},
    {"trackName": "Hit", "artistName": "Solo", "collectionName": "Hit - Single", "releaseDate": "2010-01-01"},
]
m.itunes_search = lambda name, artist: songs
m.time.sleep = lambda s: None
class O: cache = {}; cache_path = None; delay = 0; singles = False
assert m.itunes_album("Sugar", "Flo Rida Featuring Wynter", O) == "Mail on Sunday"
assert m.itunes_album("Big Sean", "Guap", O) == "Hall of Fame"
assert m.itunes_album("Hit", "Solo", O) == ""
m.itunes_search = lambda name, artist: None
O.cache = {}
assert m.itunes_album("Sugar", "Flo Rida", O) == "" and O.cache == {}
print("ok")
PY
	[ "$status" -eq 0 ]
	[[ "$output" == *ok ]]
}

@test "billboard-mp3-grouping: a cache from older matching rules keeps its hits and loses its misses" {
	run uv run --with mutagen --with pyyaml python - "$SCRIPT" "$T" <<'PY'
import importlib.util, json, sys
from pathlib import Path
spec = importlib.util.spec_from_file_location("bmg", sys.argv[1])
m = importlib.util.module_from_spec(spec); sys.modules["bmg"] = m; spec.loader.exec_module(m)
p = Path(sys.argv[2]) / "cache.json"
assert m.load_cache(p) == {m.MATCH_RULES_KEY: m.MATCH_RULES}
p.write_text(json.dumps({"a|b": "Album", "c|d": ""}))
assert m.load_cache(p) == {"a|b": "Album", m.MATCH_RULES_KEY: m.MATCH_RULES}
p.write_text(json.dumps({"a|b": "Album", "c|d": "", m.MATCH_RULES_KEY: m.MATCH_RULES}))
assert m.load_cache(p)["c|d"] == ""
print("ok")
PY
	[ "$status" -eq 0 ]
	[[ "$output" == *ok ]]
}

@test "billboard-mp3-grouping: a song with only a single takes the single's name, -S no leaves it unknown" {
	run uv run --with mutagen --with pyyaml python - "$SCRIPT" <<'PY'
import importlib.util, sys
spec = importlib.util.spec_from_file_location("bmg", sys.argv[1])
m = importlib.util.module_from_spec(spec); sys.modules["bmg"] = m; spec.loader.exec_module(m)
songs = [
    {"trackName": "Gangnam Style", "artistName": "PSY", "collectionName": "Gangnam Style - Single", "releaseDate": "2012-07-15"},
    {"trackName": "Gangnam Style", "artistName": "KIDZ BOP Kids", "collectionName": "Kidz Bop 23", "releaseDate": "2012-11-01"},
    {"trackName": "Gangnam Style", "artistName": "PSY", "collectionName": "Greatest Hits of 2012", "releaseDate": "2013-01-01"},
    {"trackName": "Hit", "artistName": "Solo", "collectionName": "Hit - Single", "releaseDate": "2010-01-01"},
    {"trackName": "Hit", "artistName": "Solo", "collectionName": "Real Album", "releaseDate": "2011-01-01"},
]
m.itunes_search = lambda name, artist: songs
m.time.sleep = lambda s: None
class O: cache = {}; cache_path = None; delay = 0; singles = True
assert m.itunes_album("Gangnam Style", "Psy", O) == "Gangnam Style - Single"
assert m.itunes_album("Hit", "Solo", O) == "Real Album"
O.cache = {}; O.singles = False
assert m.itunes_album("Gangnam Style", "Psy", O) == ""
print("ok")
PY
	[ "$status" -eq 0 ]
	[[ "$output" == *ok ]]
}

@test "billboard-mp3-grouping: clean titles, title-only retry, and an album named Party or Summer is real" {
	run uv run --with mutagen --with pyyaml python - "$SCRIPT" <<'PY'
import importlib.util, sys
spec = importlib.util.spec_from_file_location("bmg", sys.argv[1])
m = importlib.util.module_from_spec(spec); sys.modules["bmg"] = m; spec.loader.exec_module(m)
assert m.clean_title("Main Chick Feat. Chris Brown", "Kid Ink") == "Main Chick"
assert m.clean_title("Fuckwithmeyouknowigotit (feat  Rick Ross)", "Jay-Z") == "Fuckwithmeyouknowigotit"
assert m.clean_title("Miley Cyrus - Adore You", "Miley Cyrus") == "Adore You"
assert m.clean_title("I Bet (CDQ)", "Ciara") == "I Bet"
assert m.clean_title("Sugar", "Flo Rida") == "Sugar"
assert m.norm("Ke$ha") == "kesha"
albums = {
    ("Sexy And I Know It", "LMFAO"): [("Sexy and I Know It", "LMFAO", "Sorry for Party Rocking")],
    ("Bartender", ""): [("Bartender", "Lady A", "Own the Night")],
    ("Clique", "Kanye West"): [("Clique", "Kanye West", "Cruel Summer")],
}
def fake(name, artist):
    rows = albums.get((name, artist), [])
    return [{"trackName": t, "artistName": a, "collectionName": c, "releaseDate": f"2012-01-0{i}"} for i, (t, a, c) in enumerate(rows, 1)]
m.itunes_search = fake
m.time.sleep = lambda s: None
class O: cache = {}; cache_path = None; delay = 0; singles = False
assert m.itunes_album("Sexy And I Know It", "LMFAO", O) == "Sorry for Party Rocking"
albums[("Animal", "Ke$ha")] = [
    ("Animal", "Ke$ha", "Animal + Cannibal (15th Anniversary)"),
    ("Animal", "Ke$ha", "Animal (Deluxe Version)"),
    ("Animal", "Ke$ha", "Animal"),
]
albums[("Animal", "Kesha")] = albums[("Animal", "Ke$ha")]
assert m.itunes_album("Animal", "Ke$ha", O) == "Animal"      # plain over any edition
assert m.itunes_album("Bartender", "Lady", O) == "Own the Night"   # found by title alone
assert m.itunes_album("Kanye West Feat Big Sean And Jay-Z", "Clique", O) == "Cruel Summer"  # swapped
print("ok")
PY
	[ "$status" -eq 0 ]
	[[ "$output" == *ok ]]
}
