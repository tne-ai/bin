#!/usr/bin/env bats
# shellcheck disable=SC2016  # patterns deliberately match literal $VAR text in install.sh
# install-sh-tier.bats — static guard that install.sh has the -T install tier
# (r-cto-dev216-install-tiers) and validates it before anything installs.

INSTALL="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)/install.sh"

# bats test_tags=unit
@test "install.sh takes -T in getopts" {
	grep -qE 'getopts "[^"]*T:' "$INSTALL"
}

# bats test_tags=unit
@test "install.sh -T sets INSTALL_TIER and defaults it to default" {
	grep -qE '^INSTALL_TIER="\$\{INSTALL_TIER:-default\}"' "$INSTALL"
	grep -A1 -E '^\s*T\)' "$INSTALL" | grep -q 'INSTALL_TIER="\$OPTARG"'
}

# bats test_tags=unit
@test "install.sh validates the tier before pre-install.sh runs" {
	local check pre
	check=$(grep -n '^install_tier_set "\$INSTALL_TIER"' "$INSTALL" | head -1 | cut -d: -f1)
	pre=$(grep -n '^"\$SCRIPT_DIR/pre-install\.sh"' "$INSTALL" | head -1 | cut -d: -f1)
	[ -n "$check" ] && [ -n "$pre" ] && [ "$check" -lt "$pre" ]
}

# bats test_tags=unit
@test "install.sh skips optional apps in the min tier" {
	grep -B1 'install-google-chrome\.sh' "$INSTALL" | grep -q 'install_tier_at_least default'
	grep -B1 'install-messaging\.sh' "$INSTALL" | grep -q 'install_tier_at_least default'
}

# bats test_tags=unit
@test "install.sh help lists -T" {
	grep -qE '^\s*-T install tier' "$INSTALL"
}
