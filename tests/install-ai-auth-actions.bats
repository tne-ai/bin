#!/usr/bin/env bats
# install-ai-auth.sh -p claude-actions pushes a 1Password token to the Actions secret.
# op and gh are stubbed: no real secret is read or written.
bats_require_minimum_version 1.5.0

setup() {
	# the real address comes from GH_AUTH_USER in .envrc; CI has none
	GH_AUTH_USER="${GH_AUTH_USER:-ops@example.com}"
	SCRIPT="$BATS_TEST_DIRNAME/../install-ai-auth.sh"
	STUBS="$BATS_TEST_TMPDIR/stubs"
	CALLS="$BATS_TEST_TMPDIR/calls"
	mkdir -p "$STUBS"
	: >"$CALLS"
	printf '#!/bin/sh\necho "op $*" >> "%s"\ncase "$*" in *--fields*) echo not-a-real-token ;; esac\nexit 0\n' "$CALLS" >"$STUBS/op"
	printf '#!/bin/sh\necho "gh $*" >> "%s"\ncat >/dev/null\nexit 0\n' "$CALLS" >"$STUBS/gh"
	chmod +x "$STUBS/op" "$STUBS/gh"
	export OP_VAULT_DEVOPS=test-vault
}

@test "help lists the claude-actions provider and the -r flag" {
	run bash "$SCRIPT" -h
	[ "$status" -eq 0 ]
	[[ "$output" == *"claude-actions"* ]]
	[[ "$output" == *"-r REPOS"* ]]
}

@test "dry run names the repo and never calls gh secret set" {
	PATH="$STUBS:$PATH" run bash "$SCRIPT" -n -p claude-actions -a "$GH_AUTH_USER" -r tne-ai/example
	[ "$status" -eq 0 ]
	[[ "$output" == *"would set CLAUDE_CODE_OAUTH_TOKEN on tne-ai/example"* ]]
	run ! grep -q 'gh secret set' "$CALLS"
}

@test "real run pipes the 1Password value into gh secret set, not onto the command line" {
	PATH="$STUBS:$PATH" run bash "$SCRIPT" -p claude-actions -a "$GH_AUTH_USER" -r tne-ai/example
	[ "$status" -eq 0 ]
	grep -q 'gh secret set CLAUDE_CODE_OAUTH_TOKEN --repo tne-ai/example' "$CALLS"
	run ! grep -q 'not-a-real-token' "$CALLS"
}

@test "claude-actions is not part of the default 'all' run" {
	run grep -n 'PROVIDER" == "all".*claude-actions' "$SCRIPT"
	[ "$status" -ne 0 ]
}

@test "refuses to run when OP_VAULT_DEVOPS is unset" {
	unset OP_VAULT_DEVOPS
	PATH="$STUBS:$PATH" run bash "$SCRIPT" -p claude-actions -a "$GH_AUTH_USER" -r tne-ai/example
	[[ "$output" == *"OP_VAULT_DEVOPS is not set"* ]]
	run ! grep -q 'gh secret set' "$CALLS"
}
