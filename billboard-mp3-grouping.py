#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.10"
# dependencies = ["mutagen", "pyyaml"]
# ///
"""Put the chart name of Billboard MP3 and M4A files into Grouping, fix the album.

A chart snapshot MP3 has Album "Billboard 100 2012" and so hides the album the
song came from. For every MP3 under ROOT whose Album matches the chart regex
this plans two tag edits:

  * Grouping (ID3v2 GRP1, the frame Music and iTunes read) gets the chart name,
  * Album gets the real album, found in the library CSV of
    apple-music-billboard-playlists.sh (ORIGINAL rows) or by the public iTunes
    Search API (only title and artist are sent).

An M4A file (MP4 tags: Grouping is the ©grp atom, Album ©alb) is handled the
same way; its old tags are saved as JSON under -b.

A file whose folder matches the chart regex but whose Album is already the real
one only gets Grouping (source FOLDER). The Grouping text is playlists.grouping
in the rules table, "{folder}" by default, and -g TEXT overrides it; {folder} is
the folder name and {album} the Album before the fix.

Dry run by default: it only writes the report CSV. With -f it first saves each
file's old ID3v2 and ID3v1 blocks under -b, writes, and checks the result,
rolling the file back if the check fails. The ID3v1 tag is saved byte for byte:
mutagen would otherwise rewrite or drop it. TIT1 is never touched: in these
files it holds a ripper's stamp, not a grouping.

Run it as often as you like: a file that is already done is reported DONE and
skipped. Point it at the folder of source MP3s, then at Music's own media folder
to fix the copies Music holds; -m then asks Music to re-read those files (Music
does not notice outside tag edits by itself).

Environment: MUSIC_ROOT the folder to scan when none is given (default ~/Music;
the repo's .envrc sets it for the NAS), MUSIC_SHARE the network share to mount
when that folder is missing, LIB_DIR where lib-mac.sh is, for the library backup.
"""

from __future__ import annotations

import argparse
import csv
import json
import os
import re
import shutil
import subprocess
import sys
import time
import unicodedata
import urllib.parse
import urllib.request
from dataclasses import dataclass, field
from pathlib import Path

import yaml
from mutagen import MutagenError
from mutagen.id3 import GRP1, ID3, TALB, ID3NoHeaderError
from mutagen.mp4 import MP4

REPORT_COLUMNS = [
    "file",
    "title",
    "artist",
    "album",
    "grouping_new",
    "album_new",
    "source",
    "status",
]
HERE = Path(__file__).resolve().parent
RULES = HERE / "remove-music-duplicates.yaml"
REFRESH_JS = HERE / "apple-music-refresh-tracks.js"
DEFAULT_CHART_NUMBER = r"\d{0,2}[05]"
MATCH_RULES = "5"  # change it when the matching improves: old "no album" results go
MATCH_RULES_KEY = "__match_rules__"
DEFAULT_GROUPING = "{folder}"
AUDIO_SUFFIXES = (".mp3", ".m4a")
M4A_ATOMS = {
    "title": "\xa9nam",
    "artist": "\xa9ART",
    "album": "\xa9alb",
    "grouping": "\xa9grp",
}
M4A_BACKUP = ".mp4tags"
ID3V1_SIZE = 128
ID3V2_HEADER = 10
ID3V24 = 4
PROGRESS_EVERY = 200
MOUNT_WAIT_SECONDS = 15
HTTP_TIMEOUT = 30
RESULT_LIMIT = 25
NOT_AN_ALBUM = re.compile(r"\s-\s(single|ep)$", re.IGNORECASE)
EDITION = re.compile(
    r"deluxe|expanded|edition|bonus|remaster|anniversary",
    re.IGNORECASE,
)
NOT_ORIGINAL = re.compile(
    r"billboard|now that|greatest hits|best of|karaoke|tribute|workout|hits of"
    r"|# ?1|number ones",
    re.IGNORECASE,
)


@dataclass
class Options:
    """Everything one run needs, read from the command line."""

    root: Path
    album_re: re.Pattern[str]
    grouping: str = DEFAULT_GROUPING
    report: str = "-"
    library: dict[tuple[str, str], str] = field(default_factory=dict)
    no_lookup: bool = False
    delay: float = 3.0
    cache: dict[str, str] = field(default_factory=dict)
    cache_path: Path | None = None
    apply: bool = False
    backup: Path = Path()
    limit: int = 20
    verbose: bool = False
    refresh: bool = False
    singles: bool = True


def norm(text: str) -> str:
    """Return a compare key: no accents, feat. part, punctuation or leading The."""
    text = unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode()
    text = text.lower().replace("$", "s")
    text = re.sub(r"[\(\[]\s*(feat|ft|with)\b.*?[\)\]]|\s(feat|ft)\.?\s.*$", "", text)
    text = re.sub(r"[^a-z0-9 ]", " ", text)
    return re.sub(r"^the ", "", " ".join(text.split()))


def v2_length(head: bytes) -> int:
    """Return the bytes in the ID3v2 block at the file start, 0 if there is none."""
    if head[:3] != b"ID3" or len(head) < ID3V2_HEADER:
        return 0
    size = sum((head[6 + i] & 0x7F) << (7 * (3 - i)) for i in range(4))
    footer = 10 if head[5] & 0x10 else 0
    return ID3V2_HEADER + size + footer


def split_blocks(path: Path) -> tuple[bytes, bytes, bytes]:
    """Return the file as (ID3v2 block, audio, ID3v1 block); a missing one is empty."""
    data = path.read_bytes()
    tail = data[-ID3V1_SIZE:]
    v1 = tail if tail[:3] == b"TAG" else b""
    head = v2_length(data[:ID3V2_HEADER])
    return data[:head], data[head : len(data) - len(v1)], v1


def is_m4a(path: Path) -> bool:
    """Return True for an MP4 audio file, whose tags are atoms and not ID3."""
    return path.suffix.lower() == ".m4a"


def read_tags(path: Path) -> tuple[str, str, str, str]:
    """Return (title, artist, album, grouping) of an MP3 or M4A file.

    Raises ID3NoHeaderError when the file has no tag at all.
    """
    if is_m4a(path):
        atoms = MP4(path).tags
        if atoms is None:
            raise ID3NoHeaderError(str(path))
        title, artist, album, grouping = (
            str(atoms[a][0]) if atoms.get(a) else ""
            for a in (
                M4A_ATOMS["title"],
                M4A_ATOMS["artist"],
                M4A_ATOMS["album"],
                M4A_ATOMS["grouping"],
            )
        )
        return title, artist, album, grouping
    tags = ID3(path)
    return (
        text_of(tags, "TIT2"),
        text_of(tags, "TPE1"),
        text_of(tags, "TALB"),
        text_of(tags, "GRP1"),
    )


def save_m4a_backup(path: Path, opts: Options) -> None:
    """Save the old album and grouping atoms of an M4A file as JSON."""
    atoms = MP4(path).tags or {}
    old = {a: [str(v) for v in atoms.get(a, [])] for a in M4A_ATOMS.values()}
    target = opts.backup / path.relative_to(opts.root)
    target.parent.mkdir(parents=True, exist_ok=True)
    target.with_name(target.name + M4A_BACKUP).write_text(json.dumps(old))


def restore_m4a(path: Path, root: Path, backup: Path) -> None:
    """Put the saved album and grouping atoms back on an M4A file."""
    saved = backup / path.relative_to(root)
    old = json.loads(saved.with_name(saved.name + M4A_BACKUP).read_text())
    mp4 = MP4(path)
    if mp4.tags is None:
        mp4.add_tags()
    for atom in (M4A_ATOMS["album"], M4A_ATOMS["grouping"]):
        if old.get(atom):
            mp4.tags[atom] = old[atom]
        else:
            mp4.tags.pop(atom, None)
    mp4.save()


def write_m4a(path: Path, chart: str, album: str) -> None:
    """Write Grouping and Album atoms of an M4A file."""
    mp4 = MP4(path)
    if mp4.tags is None:
        mp4.add_tags()
    mp4.tags[M4A_ATOMS["grouping"]] = [chart]
    if album:
        mp4.tags[M4A_ATOMS["album"]] = [album]
    mp4.save()


def save_backup(path: Path, opts: Options) -> None:
    """Save the old ID3v2 and ID3v1 blocks of a file under the backup folder."""
    if is_m4a(path):
        save_m4a_backup(path, opts)
        return
    v2, _, v1 = split_blocks(path)
    target = opts.backup / path.relative_to(opts.root)
    target.parent.mkdir(parents=True, exist_ok=True)
    target.with_name(target.name + ".id3v2").write_bytes(v2)
    target.with_name(target.name + ".id3v1").write_bytes(v1)


def restore_file(path: Path, root: Path, backup: Path) -> None:
    """Put the saved ID3v2 and ID3v1 blocks back around the file's audio."""
    if is_m4a(path):
        restore_m4a(path, root, backup)
        return
    saved = backup / path.relative_to(root)
    v2 = saved.with_name(saved.name + ".id3v2").read_bytes()
    v1 = saved.with_name(saved.name + ".id3v1").read_bytes()
    audio = split_blocks(path)[1]
    path.write_bytes(v2 + audio + v1)


def load_library(csv_path: str | None) -> dict[tuple[str, str], str]:
    """Read the real albums from the ORIGINAL rows of the playlists script CSV."""
    found: dict[tuple[str, str], str] = {}
    if not csv_path:
        return found
    with Path(csv_path).open(newline="", encoding="utf-8") as fh:
        for row in csv.DictReader(fh):
            if row.get("action") == "ORIGINAL" and row.get("atomic_album"):
                key = (norm(row["name"]), norm(row["artist"]))
                found.setdefault(key, row["atomic_album"])
    return found


LEAD_SPLIT = re.compile(
    r"\s+(?:featuring|feat\.?|ft\.?|with|and|x|&)\s+|\s*[,/]\s*",
    re.IGNORECASE,
)


TITLE_NOISE = re.compile(
    r"\s*[\(\[]\s*(?:feat|ft|featuring|with)\b.*?[\)\]]"
    r"|\s+(?:feat|ft|featuring)\.?\s.*$"
    r"|\s*[\(\[]\s*(?:cdq|explicit|clean|radio edit)\s*[\)\]]",
    re.IGNORECASE,
)


def clean_title(name: str, artist: str) -> str:
    """Return the title without guest text, an "Artist - " prefix or a (CDQ) tag."""
    name = TITLE_NOISE.sub("", name.strip())
    lead = lead_artist(artist)
    if lead and name.lower().startswith(f"{lead.lower()} - "):
        name = name[len(lead) + 3 :]
    return name.strip() or name


def lead_artist(artist: str) -> str:
    """Return the first artist of "X & Y", "X Featuring Y" or "X, Y"."""
    return LEAD_SPLIT.split(artist.strip(), maxsplit=1)[0]


def load_cache(path: Path) -> dict[str, str]:
    """Read the lookup cache; one from older matching rules keeps hits, loses misses."""
    if not path.exists():
        return {MATCH_RULES_KEY: MATCH_RULES}
    cache: dict[str, str] = json.loads(path.read_text())
    if cache.get(MATCH_RULES_KEY) != MATCH_RULES:
        cache = {k: v for k, v in cache.items() if v and k != MATCH_RULES_KEY}
        cache[MATCH_RULES_KEY] = MATCH_RULES
    return cache


def itunes_search(name: str, artist: str) -> list[dict[str, str]] | None:
    """Ask the iTunes Search API for songs; None when the call fails."""
    query = urllib.parse.urlencode(
        {"term": f"{name} {artist}", "entity": "song", "limit": RESULT_LIMIT},
    )
    request = urllib.request.Request(
        f"https://itunes.apple.com/search?{query}",
        headers={"User-Agent": "billboard-mp3-grouping"},
    )
    try:
        with urllib.request.urlopen(request, timeout=HTTP_TIMEOUT) as resp:  # noqa: S310
            return json.load(resp).get("results", [])
    except (OSError, ValueError) as err:
        print(f"lookup failed for {name!r}: {err}", file=sys.stderr)
        return None


def itunes_album(name: str, artist: str, opts: Options) -> str:
    """Return the earliest real album holding the song, or "" if none fits."""
    key = f"{norm(name)}|{norm(artist)}"
    if key in opts.cache:
        return opts.cache[key]
    album = pick_album(name, artist, opts)
    if album == "":  # some tags swap title and artist
        album = pick_album(artist, name, opts)
    if album is None:
        return ""  # not cached: a later run tries again
    opts.cache[key] = album
    if opts.cache_path:
        text = json.dumps(opts.cache, indent=1, ensure_ascii=False)
        opts.cache_path.write_text(text)
    return album


def pick_album(name: str, artist: str, opts: Options) -> str | None:
    """Return the earliest real album of the song, "" if none, None if lookup failed."""
    name = clean_title(name, artist)
    lead = norm(lead_artist(artist))
    songs: list[dict[str, str]] = []
    for term_artist in (lead_artist(artist), ""):  # then the title alone
        results = itunes_search(name, term_artist)
        if results is None:
            return None
        time.sleep(opts.delay)
        songs = [
            r
            for r in results
            if norm(r.get("trackName", "")) == norm(name)
            and lead in norm(r.get("artistName", ""))
            and r.get("collectionName")
            and not NOT_ORIGINAL.search(r["collectionName"])
        ]
        if songs:
            break
    good = [r for r in songs if not NOT_AN_ALBUM.search(r["collectionName"])]
    if not good and opts.singles:  # no album: the song's own single or EP
        good = songs

    def order(r: dict[str, str]) -> tuple[bool, str]:
        """Sort a plain edition before a deluxe one, then by release date."""
        edition = bool(EDITION.search(r["collectionName"]))
        return edition, r.get("releaseDate", "9999")[:10]

    return min(good, key=order)["collectionName"] if good else ""


def text_of(tags: ID3, frame: str) -> str:
    """Return the first text of a frame, or "" when it is missing."""
    return str(tags[frame].text[0]) if frame in tags and tags[frame].text else ""


def encoding_for(text: str, version: int) -> int:
    """Return Latin-1 when text fits (every tool reads it), else UTF-16 or UTF-8."""
    try:
        text.encode("latin-1")
    except UnicodeEncodeError:
        return 3 if version >= ID3V24 else 1
    return 0


def write_tags(path: Path, chart: str, album: str) -> None:
    """Write Grouping and Album, keeping the ID3v2 version and the ID3v1 bytes."""
    if is_m4a(path):
        write_m4a(path, chart, album)
        return
    v1 = split_blocks(path)[2]
    tags = ID3(path)
    version = max(tags.version[1], 3)
    frame = GRP1(encoding=encoding_for(chart, version), text=[chart])
    tags.setall("GRP1", [frame])
    if album:
        real = TALB(encoding=encoding_for(album, version), text=[album])
        tags.setall("TALB", [real])
    tags.save(path, v1=0, v2_version=version)
    if v1:
        with path.open("ab") as fh:
            fh.write(v1)


def verify(path: Path, chart: str, album: str, v1: bytes) -> bool:
    """Read the file back: Grouping, Album and the ID3v1 bytes must be as planned."""
    if is_m4a(path):
        _, _, now_album, now_chart = read_tags(path)
        return now_chart == chart and (not album or now_album == album)
    tags = ID3(path)
    return (
        text_of(tags, "GRP1") == chart
        and (not album or text_of(tags, "TALB") == album)
        and split_blocks(path)[2] == v1
    )


def plan_file(path: Path, opts: Options) -> dict[str, str]:
    """Return the report row for one file: what would change and where from."""
    row = dict.fromkeys(REPORT_COLUMNS, "")
    row["file"] = str(path)
    try:
        title, artist, album, grouping = read_tags(path)
    except ID3NoHeaderError:
        row["status"] = "NO-TAG"
        return row
    except (OSError, MutagenError) as err:
        row["status"] = "UNREADABLE"
        print(f"cannot read {path}: {err}", file=sys.stderr)
        return row
    row.update(title=title, artist=artist, album=album)
    folder = path.parent.name
    if not (opts.album_re.search(album) or opts.album_re.search(folder)):
        row["status"] = "SKIP"
        return row
    chart = opts.grouping.format(folder=folder, album=album)
    if not opts.album_re.search(album):
        # the album is already the real one: only the chart name is missing
        row.update(grouping_new=chart, source="FOLDER")
        row["status"] = "DONE" if grouping == chart else "PLAN"
        return row
    key = (norm(row["title"]), norm(row["artist"]))
    real = opts.library.get(key, "")
    row["source"] = "LIBRARY" if real else "UNKNOWN"
    if not real and not opts.no_lookup:
        real = itunes_album(row["title"], row["artist"], opts)
        row["source"] = "ITUNES" if real else "UNKNOWN"
    row.update(grouping_new=chart, album_new=real, status="PLAN")
    if grouping == chart and not real:
        row["status"] = "DONE"
    return row


def apply_row(path: Path, row: dict[str, str], opts: Options) -> bool:
    """Write one planned file, check it, and roll it back if the check fails."""
    v1 = b"" if is_m4a(path) else split_blocks(path)[2]
    save_backup(path, opts)
    try:
        write_tags(path, row["grouping_new"], row["album_new"])
        ok = verify(path, row["grouping_new"], row["album_new"], v1)
    except Exception as err:
        print(f"write failed for {path}: {err}", file=sys.stderr)
        ok = False
    if not ok:
        restore_file(path, opts.root, opts.backup)
    return ok


def run(opts: Options) -> int:
    """Scan the folder, write the report, and apply the plan when asked."""
    counts: dict[str, int] = {}
    changed = failed = 0
    files = sorted(
        p
        for p in opts.root.rglob("*")
        if p.suffix.lower() in AUDIO_SUFFIXES and not p.name.startswith(".")
    )
    if opts.report == "-":
        out = sys.stdout
    else:
        out = Path(opts.report).open("w", newline="", encoding="utf-8")
    with out:
        writer = csv.DictWriter(out, REPORT_COLUMNS, lineterminator="\n")
        writer.writeheader()
        for number, path in enumerate(files, 1):
            row = plan_file(path, opts)
            if opts.apply and row["status"] == "PLAN" and changed < opts.limit:
                if apply_row(path, row, opts):
                    row["status"] = "WRITTEN"
                    changed += 1
                else:
                    row["status"] = "FAILED"
                    failed += 1
            counts[row["status"]] = counts.get(row["status"], 0) + 1
            if row["status"] != "SKIP" or opts.verbose:
                writer.writerow(row)
            if number % PROGRESS_EVERY == 0:
                print(f"{number}/{len(files)} files", file=sys.stderr)
    summary = ", ".join(f"{k} {v}" for k, v in sorted(counts.items()))
    print(
        f"{len(files)} MP3/M4A files under {opts.root}: {summary or 'none'}",
        file=sys.stderr,
    )
    if opts.apply:
        print(f"old tags saved under {opts.backup}", file=sys.stderr)
    if opts.refresh and opts.apply and changed:
        refresh_music(opts.album_re.pattern)
    return 1 if failed else 0


def restore(root: Path, backup: Path) -> int:
    """Put back every file's old tags from a backup folder."""
    done = 0
    saved_tags = [*backup.rglob("*.id3v2"), *backup.rglob(f"*{M4A_BACKUP}")]
    for saved in sorted(saved_tags):
        path = root / saved.relative_to(backup).with_suffix("")
        if path.exists():
            restore_file(path, root, backup)
            done += 1
    print(f"restored the tags of {done} files from {backup}", file=sys.stderr)
    return 0


def playlists_setting(key: str, default: str) -> str:
    """Return playlists.KEY from the rules table the other scripts share."""
    try:
        return str(yaml.safe_load(RULES.read_text())["playlists"][key])
    except (OSError, KeyError, TypeError, yaml.YAMLError):
        return default


def chart_regex(number: str) -> str:
    """Return the regex of "Billboard <number>"; number is a regex such as 40|100."""
    return rf"^billboard\s+(?:hot\s+)?(?:{number})\b"


def tool(name: str) -> str:
    """Return the full path of a command, or stop with a clear message."""
    found = shutil.which(name)
    if not found:
        sys.exit(f"{name} is not installed or not on PATH")
    return found


def call(argv: list[str]) -> subprocess.CompletedProcess[str]:
    """Run a command with a fixed argument list and capture its output."""
    return subprocess.run(  # noqa: S603
        argv,
        capture_output=True,
        text=True,
        check=False,
    )


def ensure_root(root: str | None) -> Path:
    """Return the folder to scan, mounting MUSIC_SHARE first if it is missing."""
    if not root:
        sys.exit("no folder: pass one or set MUSIC_ROOT")
    share = os.environ.get("MUSIC_SHARE")
    if not Path(root).is_dir() and share:
        print(f"{root} is missing, mounting {share}", file=sys.stderr)
        call([tool("osascript"), "-e", f'mount volume "{share}"'])
        for _ in range(MOUNT_WAIT_SECONDS):
            if Path(root).is_dir():
                break
            time.sleep(1)
    if not Path(root).is_dir():
        sys.exit(
            f"{root} is not a folder. Pass one, or set MUSIC_ROOT "
            "(and MUSIC_SHARE to mount it).",
        )
    return Path(root)


def backup_library() -> None:
    """Copy the Music library with lib-mac.sh before Music is asked to change."""
    lib = Path(os.environ.get("LIB_DIR", HERE.parent / "lib")) / "lib-mac.sh"
    if not lib.is_file():
        sys.exit(f"cannot back up the Music library: {lib} not found, set LIB_DIR")
    script = 'source "$1" && mac_music_backup'
    done = call([tool("bash"), "-c", script, "_", str(lib)])
    if done.returncode != 0:
        sys.exit(f"library backup failed, not refreshing Music: {done.stderr.strip()}")
    saved = done.stdout.strip().splitlines()[-1]
    print(f"library backed up to {saved}", file=sys.stderr)


def refresh_music(pattern: str) -> None:
    """Back up the library, then have Music re-read the tracks of the charts."""
    backup_library()
    done = call([tool("osascript"), "-l", "JavaScript", str(REFRESH_JS), pattern])
    print(done.stdout.strip() or done.stderr.strip(), file=sys.stderr)


def parse_args() -> argparse.Namespace:
    """Read the command line."""
    ap = argparse.ArgumentParser(
        description=__doc__,
        formatter_class=argparse.RawDescriptionHelpFormatter,
    )
    ap.add_argument(
        "root",
        nargs="?",
        default=os.environ.get("MUSIC_ROOT", str(Path.home() / "Music")),
        help="folder of MP3s (default: $MUSIC_ROOT, else ~/Music)",
    )
    ap.add_argument("-d", action="store_true", help="debug: show the tracebacks")
    ap.add_argument("-v", action="store_true", help="verbose: report every file")
    ap.add_argument("-n", action="store_true", help="dry run, the default")
    ap.add_argument("-f", action="store_true", help="force: save old tags, then write")
    ap.add_argument(
        "-a",
        dest="album_re",
        default=None,
        help="Album regex of a chart snapshot; overrides -z",
    )
    ap.add_argument(
        "-z",
        dest="number",
        default=playlists_setting("chart_number", DEFAULT_CHART_NUMBER),
        help='regex of the number after "Billboard" (default: playlists.chart_number)',
    )
    ap.add_argument(
        "-g",
        dest="grouping",
        default=playlists_setting("grouping", DEFAULT_GROUPING),
        help="Grouping text; {folder} is the folder name, {album} the old Album "
        "(default: playlists.grouping)",
    )
    ap.add_argument(
        "-o",
        dest="report",
        default="-",
        help="CSV report (default stdout)",
    )
    ap.add_argument("-L", dest="library", help="playlists script CSV, real albums")
    ap.add_argument(
        "-b",
        dest="backup",
        help="folder for the saved old tags (default ~/Music/billboard-tag-backup-*)",
    )
    ap.add_argument(
        "-l",
        dest="limit",
        type=int,
        default=20,
        help="most files per -f run",
    )
    ap.add_argument(
        "-N",
        dest="no_lookup",
        action="store_true",
        help="no iTunes lookups",
    )
    ap.add_argument(
        "-c",
        dest="cache",
        default=str(Path.home() / ".cache" / "billboard-mp3-grouping.json"),
        help="remembers iTunes lookups between runs",
    )
    ap.add_argument(
        "-s",
        dest="delay",
        type=float,
        default=3.0,
        help="seconds between iTunes calls (their limit is about 20 a minute)",
    )
    ap.add_argument(
        "-S",
        dest="singles",
        choices=("yes", "no"),
        default=playlists_setting("singles", "yes"),
        help="use the iTunes single or EP when a song has no album (playlists.singles)",
    )
    ap.add_argument(
        "-m",
        dest="refresh",
        action="store_true",
        help="after -f, back up the library and have Music re-read changed files",
    )
    ap.add_argument(
        "-R",
        dest="restore",
        help="put the tags of this backup folder back",
    )
    return ap.parse_args()


def main() -> int:
    """Run the tool."""
    args = parse_args()
    root = ensure_root(args.root)
    if args.restore:
        return restore(root, Path(args.restore))
    cache_path = Path(args.cache)
    cache_path.parent.mkdir(parents=True, exist_ok=True)
    stamp = time.strftime("%Y%m%d-%H%M%S")
    backup = args.backup or Path.home() / "Music" / f"billboard-tag-backup-{stamp}"
    opts = Options(
        root=root,
        album_re=re.compile(args.album_re or chart_regex(args.number), re.IGNORECASE),
        grouping=args.grouping,
        report=args.report,
        library=load_library(args.library),
        no_lookup=args.no_lookup,
        delay=args.delay,
        cache=load_cache(cache_path),
        cache_path=cache_path,
        apply=args.f,
        backup=Path(backup),
        limit=args.limit,
        verbose=args.v,
        refresh=args.refresh,
        singles=args.singles == "yes",
    )
    return run(opts)


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, ValueError, KeyError) as err:
        if "-d" in sys.argv:
            raise
        sys.exit(f"error: {err}")
