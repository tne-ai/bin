#!/usr/bin/env bats
# darktable-install.bats: darktable installs from the upstream arm64 dmg with an opt-in
# Gatekeeper bypass (-g), and is skipped on Intel because no x86_64 dmg is published.
#
# Run: bats tests/darktable-install.bats

bats_require_minimum_version 1.5.0

setup() {
	BIN_DIR="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
}

@test "darktable uses mac_dmg_install with -g" {
	grep -q 'mac_dmg_install -g darktable' "$BIN_DIR/install-photo-video-tools.sh"
}

@test "darktable url is arm64 only" {
	run grep -n 'darktable-.*x86_64' "$BIN_DIR/install-photo-video-tools.sh"
	[ "$status" -eq 1 ]
	grep -qF "darktable-\$DARKTABLE_VERSION-arm64.dmg" "$BIN_DIR/install-photo-video-tools.sh"
}

@test "script parses" {
	bash -n "$BIN_DIR/install-photo-video-tools.sh"
}

@test "darktable AI models install from the darktable-ai release into the models dir" {
	# shellcheck disable=SC2016 # the single quotes are literal on purpose
	grep -qF 'darktable-org/darktable-ai/releases/download/$DARKTABLE_AI_TAG/$model.dtmodel' "$BIN_DIR/install-photo-video-tools.sh"
	grep -qF '.local/share/darktable/models' "$BIN_DIR/install-photo-video-tools.sh"
	# shellcheck disable=SC2016 # the single quotes are literal on purpose
	grep -q 'DARKTABLE_AI_TAG:-release-\${DARKTABLE_VERSION%.\*}.0' "$BIN_DIR/install-photo-video-tools.sh"
}

@test "darktable AI model loop installs the default set, skips existing, warns on failure" {
	f="$BIN_DIR/install-photo-video-tools.sh"
	for m in denoise-nind rawdenoise-nind upscale-realplksr mask-object-sam21-small; do
		grep -q "DARKTABLE_AI_MODELS:-.*$m" "$f"
	done
	grep -q 'already installed' "$f"
	grep -q 'failed to install darktable AI model' "$f"
}

@test "darktable AI model loop unpacks a dtmodel zip and is idempotent" {
	# Extract just the loop and run it against a local zip served via a stub curl.
	work="$BATS_TEST_TMPDIR"
	mkdir -p "$work/src/fake-model" "$work/bin"
	echo '{}' >"$work/src/fake-model/config.json"
	(cd "$work/src" && zip -qr "$work/fake-model.dtmodel" fake-model)
	# shellcheck disable=SC2016 # the single quotes are literal on purpose
	printf '#!/usr/bin/env bash\nwhile [[ $# -gt 1 ]]; do [[ $1 == -o ]] && out=$2; shift; done\ncp "%s/fake-model.dtmodel" "$out"\n' "$work" >"$work/bin/curl"
	chmod +x "$work/bin/curl"
	sed -n '/^DARKTABLE_AI_TAG=/,/^log_verbose "Enable in darktable/p' "$BIN_DIR/install-photo-video-tools.sh" >"$work/loop.sh"
	run env PATH="$work/bin:$PATH" HOME="$work/home" FORCE=false DARKTABLE_VERSION=5.6.2 DARKTABLE_AI_MODELS=fake-model \
		bash -c 'log_verbose(){ :; }; log_warning(){ echo "WARN $*"; }; set -ueo pipefail; source "$1"' _ "$work/loop.sh"
	[ "$status" -eq 0 ]
	[ -f "$work/home/.local/share/darktable/models/fake-model/config.json" ]
	[[ $output != *WARN* ]]
	# second run: curl removed from PATH stub; existing dir must be skipped, no warning
	rm "$work/bin/curl"
	run env PATH="$work/bin:$PATH" HOME="$work/home" FORCE=false DARKTABLE_VERSION=5.6.2 DARKTABLE_AI_MODELS=fake-model \
		bash -c 'log_verbose(){ :; }; log_warning(){ echo "WARN $*"; }; set -ueo pipefail; source "$1"' _ "$work/loop.sh"
	[ "$status" -eq 0 ]
	[[ $output != *WARN* ]]
}

@test "darktable AI model loop warns instead of aborting when the download fails" {
	work="$BATS_TEST_TMPDIR"
	mkdir -p "$work/bin"
	printf '#!/usr/bin/env bash\nexit 22\n' >"$work/bin/curl"
	chmod +x "$work/bin/curl"
	sed -n '/^DARKTABLE_AI_TAG=/,/^log_verbose "Enable in darktable/p' "$BIN_DIR/install-photo-video-tools.sh" >"$work/loop.sh"
	run env PATH="$work/bin:$PATH" HOME="$work/home" FORCE=false DARKTABLE_VERSION=5.6.2 DARKTABLE_AI_MODELS=nope \
		bash -c 'log_verbose(){ :; }; log_warning(){ echo "WARN $*"; }; set -ueo pipefail; source "$1"' _ "$work/loop.sh"
	[ "$status" -eq 0 ]
	[[ $output == *"WARN failed to install darktable AI model nope"* ]]
}
