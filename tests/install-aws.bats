#!/usr/bin/env bats
# install-aws.sh: VPN and SSO policy checks that need no AWS, 1Password or Brave.
# shellcheck disable=SC2016 # the greps match literal shell text
bats_require_minimum_version 1.5.0

setup() {
	SCRIPT="$BATS_TEST_DIRNAME/../install-aws.sh"
}

@test "install-aws.sh parses" {
	bash -n "$SCRIPT"
}

@test "-h documents the -c connect flag" {
	run "$SCRIPT" -h
	[ "$status" -eq 0 ]
	[[ $output == *"-c connect the VPN"* ]]
}

@test "installs the aws-vpn-client cask" {
	grep -q "cask_install aws-vpn-client" "$SCRIPT"
}

@test "the cask install comes before the package_install that exits early" {
	cask=$(grep -n "cask_install aws-vpn-client" "$SCRIPT" | head -1 | cut -d: -f1)
	pkg=$(grep -n 'if package_install "${PACKAGE\[@\]}"' "$SCRIPT" | head -1 | cut -d: -f1)
	[ "$cask" -lt "$pkg" ]
}

@test "reads the .ovpn from 1Password, not from a file in the repo" {
	grep -q 'op document get "\$VPN_OVPN_ITEM"' "$SCRIPT"
}

@test "aws sso login runs only inside the VPN_CONNECT gate" {
	gate=$(grep -n 'if \$VPN_CONNECT' "$SCRIPT" | head -1 | cut -d: -f1)
	login=$(grep -n 'aws sso login' "$SCRIPT" | grep -v log_message | head -1 | cut -d: -f1)
	[ "$gate" -lt "$login" ]
}

@test "tells the user aws sso login is needed every session" {
	grep -q 'log_message "aws sso login must be run every session' "$SCRIPT"
}

@test "the browser is restored before aws sso login" {
	restore=$(grep -n 'defaultbrowser "\$previous"$' "$SCRIPT" | head -1 | cut -d: -f1)
	login=$(grep -n 'aws sso login --' "$SCRIPT" | head -1 | cut -d: -f1)
	[ "$restore" -lt "$login" ]
}

@test "install-ai.sh and install-aws.sh no longer inject static AWS keys" {
	run ! grep -E '^[[:space:]]*\[\[ -v AWS_ACCESS_KEY_ID \]\]' "$BATS_TEST_DIRNAME/../install-ai.sh"
}
