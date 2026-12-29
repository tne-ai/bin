#!/usr/bin/env bats
# apple-music-album-judge.bats — apple-music-album-judge.sh with a stub claude (no network, no cost).
# Needs lib-ai.sh with ai_ask_json: set LIB_DIR to a lib checkout that has it.

bats_require_minimum_version 1.5.0

SRC_DIR="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
SCRIPT="$SRC_DIR/apple-music-album-judge.sh"

stub_reply() { export STUB_REPLY="$1"; }

setup() {
	command -v jq >/dev/null || skip "jq needed"
	command -v yq >/dev/null || skip "yq needed"
	LIB_DIR="${LIB_DIR:-$SRC_DIR/../lib}"
	grep -q 'ai_ask_json()' "$LIB_DIR/lib-ai.sh" 2>/dev/null || skip "lib-ai.sh with ai_ask_json not found (set LIB_DIR)"
	T="$(mktemp -d)"
	mkdir -p "$T/bin" "$T/ws/git"
	cp "$LIB_DIR"/lib-ai.sh "$LIB_DIR"/lib-util.sh "$LIB_DIR"/lib-debug.sh "$LIB_DIR"/include.sh "$T/ws/git/"
	# the stub answers `auth status`; otherwise it counts the call and prints $STUB_REPLY (and reads stdin like claude -p)
	cat >"$T/bin/claude" <<'STUB'
#!/usr/bin/env bash
if [[ "$1" == auth ]]; then echo '{"loggedIn":true,"authMethod":"claude.ai"}'; exit 0; fi
cat >/dev/null
echo x >>"$STUB_CALLS"
[[ -n "${STUB_FAIL:-}" ]] && exit 1
printf '%s\n' "$STUB_REPLY"
STUB
	chmod +x "$T/bin/claude"
	export STUB_CALLS="$T/calls"
	: >"$STUB_CALLS"
	stub_reply '{"is_error":false,"result":"{\"same\": true, \"reason\": \"edition only\"}"}'
	printf 'Fleetwood Mac\tRumours\tRumours (Deluxe Edition)\tsame\nFleetwood Mac\tRumours\tTusk\tdifferent\nU2\tThe Joshua Tree\tJoshua Tree\tsame\n' >"$T/eval.tsv"
}

teardown() { rm -rf "$T"; }

judge() { run env PATH="$T/bin:$PATH" WS_DIR="$T/ws" HOME="$T/home" "$SCRIPT" -c "$T/cache.json" "$@" </dev/null; }
calls() { wc -l <"$STUB_CALLS" | tr -d ' '; }

@test "album-judge: -h lists the standard flags" {
	run "$SCRIPT" -h </dev/null
	[ "$status" -eq 0 ]
	for f in -d -v -n -f -i -e; do [[ $output == *"$f"* ]]; done
}

@test "album-judge: no input is an error" {
	judge
	[ "$status" -ne 0 ]
	[[ $output == *"-i"* ]]
}

@test "album-judge: the script decides the clear cases and asks the model only for the rest" {
	judge -e "$T/eval.tsv" -o "$T/out.csv"
	[ "$status" -eq 0 ]
	[ "$(calls)" -eq 1 ]
	grep -q 'Rumours (Deluxe Edition)","same","same","edition only","MODEL","ok"' "$T/out.csv"
	grep -q 'Tusk","different","different","no word in common","DIFFERENT","ok"' "$T/out.csv"
	grep -q 'Joshua Tree","same","same","same after case and punctuation","SAME","ok"' "$T/out.csv"
}

@test "album-judge: -n asks no model and an undecided pair is UNSURE, so different" {
	judge -n -e "$T/eval.tsv" -o "$T/out.csv"
	[ "$status" -eq 1 ]
	[ "$(calls)" -eq 0 ]
	grep -q '"UNSURE","MISS"' "$T/out.csv"
}

@test "album-judge: a model answer is cached and the rerun asks nothing" {
	judge -e "$T/eval.tsv" -o "$T/out.csv"
	judge -e "$T/eval.tsv" -o "$T/out2.csv"
	[ "$(calls)" -eq 1 ]
	grep -q '"CACHE","ok"' "$T/out2.csv"
}

@test "album-judge: -f ignores the cache" {
	judge -e "$T/eval.tsv" -o "$T/out.csv"
	judge -f -e "$T/eval.tsv" -o "$T/out2.csv"
	[ "$(calls)" -eq 2 ]
}

@test "album-judge: a failed or unreadable answer is UNSURE, different and not cached" {
	STUB_FAIL=1 judge -e "$T/eval.tsv" -o "$T/out.csv"
	[ "$status" -eq 1 ]
	grep -q '"no usable answer","UNSURE","MISS"' "$T/out.csv"
	[ "$(jq 'length' "$T/cache.json")" -eq 0 ]
	stub_reply '{"is_error":false,"result":"Sure! Here you go."}'
	judge -e "$T/eval.tsv" -o "$T/out2.csv"
	grep -q '"UNSURE","MISS"' "$T/out2.csv"
}

@test "album-judge: -i reads every WARN pair, the model call does not eat the list" {
	cat >"$T/report.csv" <<'CSV'
"action","class","cloud","kind","local","ext","name","artist","album","duration","bitrate","plays","added","id","group","note"
"WARN","delisted","no longer available","AAC","no","","S1","Adele","21 (Deluxe Edition)","1","1","1","2016","1","","only copy is on ""21"" (id 2, matched)"
"WARN","delisted","no longer available","AAC","no","","S2","Queen","Greatest Hits II","1","1","1","2016","3","","only copy is on ""Greatest Hits"" (id 4, matched)"
"DELETE","dup","matched","AAC","yes","m4a","S3","Adele","21","1","1","1","2016","5","","kept"
CSV
	judge -i "$T/report.csv" -o "$T/out.csv"
	[ "$status" -eq 0 ]
	[ "$(calls)" -eq 2 ]
	[ "$(grep -c '"MODEL"' "$T/out.csv")" -eq 2 ]
	[[ $output == *"2 album pairs judged"* ]]
}

# yq read "A: B" as an object and the row vanished; each of the four rows must reach a verdict
@test "album-judge: a colon in an album or note is read as text, every WARN row gets a verdict" {
	cat >"$T/report.csv" <<'CSV'
"action","class","cloud","kind","local","ext","name","artist","album","duration","bitrate","plays","added","id","group","note"
"WARN","delisted","no longer available","AAC","no","","S1","Max Richter","Recomposed by Max Richter: Vivaldi, The Four Seasons (Deluxe Version)","1","1","1","2016","1","","only copy is on ""Recomposed By Max Richter: Vivaldi, The Four Seasons"" (id 2, subscription)"
"WARN","delisted","no longer available","AAC","no","","S2","Bee Gees","Staying Alive (Soundtrack)","1","1","1","2016","3","","only copy is on ""Timeless: The All-Time Greatest Hits"" (id 4, subscription)"
"WARN","delisted","no longer available","AAC","no","","S3","Elvin Bishop","20th Century Masters - The Millennium Collection: The Best of Elvin Bishop","1","1","1","2016","5","","only copy is on ""Awesome Mix Vol.1 from AGR"" (id 6, matched)"
"WARN","delisted","no longer available","AAC","no","","S4","Abba","Arrival","1","1","1","2016","7","","only copy is on ""Gold"" (id 8, matched)"
CSV
	judge -n -i "$T/report.csv" -o "$T/out.csv"
	[ "$status" -eq 0 ]
	[[ $output == *"4 album pairs judged"* ]]
	grep -q '"Recomposed by Max Richter: Vivaldi, The Four Seasons (Deluxe Version)","Recomposed By Max Richter: Vivaldi, The Four Seasons","false","[^"]*","UNSURE"' "$T/out.csv"
	grep -q '"Timeless: The All-Time Greatest Hits"' "$T/out.csv"
	grep -q 'Awesome Mix Vol.1 from AGR' "$T/out.csv"
}
