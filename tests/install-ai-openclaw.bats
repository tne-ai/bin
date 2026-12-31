#!/usr/bin/env bats
# install-ai.sh must not install OpenClaw unless asked with -o.
bats_require_minimum_version 1.5.0

setup() {
	SCRIPT="$BATS_TEST_DIRNAME/../install-ai.sh"
	OPENCLAW_SCRIPT="$BATS_TEST_DIRNAME/../install-openclaw.sh"
}

@test "install-ai.sh help lists the -o flag as off by default" {
	run "$SCRIPT" -h
	[ "$status" -eq 0 ]
	[[ "$output" == *"-o install OpenClaw (off by default)"* ]]
}

@test "install-ai.sh defaults OPENCLAW to false" {
	grep -q "OPENCLAW=\"\${OPENCLAW:-false}\"" "$SCRIPT"
}

@test "install-ai.sh calls install-openclaw.sh only inside the OPENCLAW guard" {
	run grep -n -B1 'install-openclaw.sh"' "$SCRIPT"
	[[ "$output" == *'log_verbose "install OpenClaw bridge'* ]]
	run grep -n -B3 'log_verbose "install OpenClaw bridge' "$SCRIPT"
	[[ "$output" == *"if \$OPENCLAW; then"* ]]
}

@test "install-openclaw.sh configures Kimi and DashScope" {
	grep -q 'openclaw models auth login --provider kimi' "$OPENCLAW_SCRIPT"
	grep -q 'openclaw setup dashscope' "$OPENCLAW_SCRIPT"
}
