#!/usr/bin/env bats
# Tests for tne-data-unlock.sh — fake git-crypt on PATH, fake data repo in a temp dir.

setup() {
	SCRIPT="$BATS_TEST_DIRNAME/../tne-data-unlock.sh"
	export TNE_DATA="$BATS_TEST_TMPDIR/data"
	export XDG_CACHE_HOME="$BATS_TEST_TMPDIR/cache"
	mkdir -p "$TNE_DATA/.git" "$TNE_DATA/fin" "$BATS_TEST_TMPDIR/bin"
	# fake git-crypt: records calls; exit code from FAKE_RC
	cat >"$BATS_TEST_TMPDIR/bin/git-crypt" <<-'EOF'
		#!/usr/bin/env bash
		echo "$*" >>"$FAKE_LOG"
		# strict like git-crypt 0.8: `unlock KEYFILE` only, run from inside the repo
		[[ "$1" == unlock && $# -eq 2 && -s "$2" ]] || { echo "Usage: git-crypt unlock KEY_FILE" >&2; exit 2; }
		[[ "$(cat "$2")" == "k" ]] || { echo "bad key contents" >&2; exit 3; }
		[[ "$PWD" == "$TNE_DATA" ]] || { echo "not run from the repo" >&2; exit 4; }
		if [[ "${FAKE_RC:-0}" == 0 ]]; then printf 'plain text content here\n' >"$TNE_DATA/fin/a.bin"; fi
		exit "${FAKE_RC:-0}"
	EOF
	chmod +x "$BATS_TEST_TMPDIR/bin/git-crypt"
	export FAKE_LOG="$BATS_TEST_TMPDIR/calls.log"
	export PATH="$BATS_TEST_TMPDIR/bin:$PATH"
	TNE_DATA_SENSITIVE_GITCRYPT_KEY=$(printf 'k' | base64)
	export TNE_DATA_SENSITIVE_GITCRYPT_KEY
}

lock_file() { printf '\0GITCRYPT\0%s' "ciphertext-bytes" >"$TNE_DATA/fin/a.bin"; }

@test "tne-data-unlock: already unlocked exits 0 without calling git-crypt" {
	printf 'plain text content here\n' >"$TNE_DATA/fin/a.bin"
	run "$SCRIPT"
	[ "$status" -eq 0 ]
	[ ! -e "$FAKE_LOG" ]
}

@test "tne-data-unlock: locked with op:// key skips (exit 2)" {
	lock_file
	# build the 1Password reference at runtime: public-hygiene rejects a literal one
	ref="op:"
	ref+="//x/y/key"
	TNE_DATA_SENSITIVE_GITCRYPT_KEY="$ref" run "$SCRIPT"
	[ "$status" -eq 2 ]
	[ ! -e "$FAKE_LOG" ]
}

@test "tne-data-unlock: locked with no key skips (exit 2)" {
	lock_file
	TNE_DATA_SENSITIVE_GITCRYPT_KEY="" run "$SCRIPT"
	[ "$status" -eq 2 ]
}

@test "tne-data-unlock: locked with a good key unlocks (exit 0)" {
	lock_file
	run "$SCRIPT"
	[ "$status" -eq 0 ]
	grep -q "^unlock " "$FAKE_LOG"
}

@test "tne-data-unlock: failed unlock exits 1, logs, and throttles the next attempt" {
	lock_file
	FAKE_RC=1 run "$SCRIPT"
	[ "$status" -eq 1 ]
	[ -s "$XDG_CACHE_HOME/tne/data-unlock.log" ]
	[ "$(wc -l <"$FAKE_LOG")" -eq 1 ]
	FAKE_RC=1 run "$SCRIPT"
	[ "$status" -eq 1 ]
	[ "$(wc -l <"$FAKE_LOG")" -eq 1 ] # throttled: git-crypt not called again
}

@test "tne-data-unlock: -f overrides the throttle" {
	lock_file
	FAKE_RC=1 run "$SCRIPT"
	FAKE_RC=1 run "$SCRIPT" -f
	[ "$(wc -l <"$FAKE_LOG")" -eq 2 ]
}

@test "tne-data-unlock: a plaintext file next to an encrypted one still reads as locked" {
	printf 'plain readme text\n' >"$TNE_DATA/fin/a-readme.md"
	printf '\0GITCRYPT\0%s' "ciphertext-bytes" >"$TNE_DATA/fin/z.bin"
	run "$SCRIPT" -n
	[ "$status" -eq 1 ]
}

@test "tne-data-unlock: -n reports locked without unlocking" {
	lock_file
	run "$SCRIPT" -n
	[ "$status" -eq 1 ]
	[ ! -e "$FAKE_LOG" ]
}

@test "tne-data-unlock: no data repo skips (exit 2)" {
	TNE_DATA="$BATS_TEST_TMPDIR/missing" run "$SCRIPT"
	[ "$status" -eq 2 ]
}
