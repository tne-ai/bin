#!/usr/bin/env bats
# The dev layer appends to permissions.allow and never removes the user's rules.
bats_require_minimum_version 1.5.0

setup() {
	SCRIPT="$BATS_TEST_DIRNAME/../install-claude-dev-permissions.sh"
	DEFAULTS_FILE="$BATS_TEST_DIRNAME/../config/claude-dev-permissions.json"
	ENSURE_PATH="${TNE_REPO:-$HOME/ws/git/src/sys/tne-plugins}/plugins/tne/scripts/cai-settings-ensure.py"
	TMP="$(mktemp -d)"
}

teardown() { rm -rf "$TMP"; }

@test "defaults file is valid JSON with only append entries" {
	run jq -e '.defaults | all(.mode == "append")' "$DEFAULTS_FILE"
	[ "$status" -eq 0 ]
}

@test "no rule allows main, force or --admin" {
	run ! grep -E '"Bash\(.*(main|force|--admin| -f )' "$DEFAULTS_FILE"
}

@test "-h prints usage" {
	run "$SCRIPT" -h
	[ "$status" -eq 0 ]
	[[ $output == *usage* ]]
}

@test "missing tne-plugins script changes nothing and exits 0" {
	echo '{"permissions":{"allow":["Bash(ls)"]}}' >"$TMP/s.json"
	ENSURE="$TMP/none.py" SETTINGS="$TMP/s.json" run "$SCRIPT"
	[ "$status" -eq 0 ]
	[ "$(jq -c '.permissions.allow' "$TMP/s.json")" = '["Bash(ls)"]' ]
}

@test "appends and keeps the user's rule" {
	[ -f "$ENSURE_PATH" ] || skip "tne-plugins checkout lacks the script"
	grep -q '"append"' "$ENSURE_PATH" || skip "cai-settings-ensure.py has no append mode yet"
	echo '{"permissions":{"allow":["Bash(ls)"]}}' >"$TMP/s.json"
	ENSURE="$ENSURE_PATH" SETTINGS="$TMP/s.json" run "$SCRIPT"
	[ "$status" -eq 0 ]
	jq -e '.permissions.allow | index("Bash(ls)") == 0 and (index("Bash(gh pr create --draft *)") != null)' "$TMP/s.json"
}

@test "-n changes nothing" {
	[ -f "$ENSURE_PATH" ] || skip "tne-plugins checkout lacks the script"
	echo '{"permissions":{"allow":["Bash(ls)"]}}' >"$TMP/s.json"
	ENSURE="$ENSURE_PATH" SETTINGS="$TMP/s.json" run "$SCRIPT" -n
	[ "$(jq -c '.permissions.allow' "$TMP/s.json")" = '["Bash(ls)"]' ]
}
