#!/usr/bin/env bash
## Append the dev layer of Claude Code permission rules to settings.json.
## Rules live in config/claude-dev-permissions.json (r-cto-dev205, layers).
## Uses the tne plugin's cai-settings-ensure.py in append mode: it only adds
## missing rules and never removes or changes your own.
## usage: install-claude-dev-permissions.sh [-h] [-d] [-v] [-n] [-f]
set -eu
SCRIPTNAME="$(basename "$0")"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TNE_REPO="${TNE_REPO:-${WS_DIR:-$HOME/ws}/git/src/sys/tne-plugins}"
DEFAULTS="${DEFAULTS:-$SCRIPT_DIR/config/claude-dev-permissions.json}"
SETTINGS="${SETTINGS:-${CLAUDE_CONFIG_DIR:-$HOME/.claude}/settings.json}"
ENSURE="${ENSURE:-$TNE_REPO/plugins/tne/scripts/cai-settings-ensure.py}"
DRY_RUN=false
VERBOSE=false
FORCE=false
OPTIND=1
while getopts "hdvnf" opt; do
	case "$opt" in
	h)
		cat <<-USAGE
			Append dev permission rules to $SETTINGS
			usage: $SCRIPTNAME [ flags ]
			flags:
			  -h help
			  -d debug (set -x)
			  -v verbose
			  -n dry run: show what would be added, change nothing
			  -f force: exit 1 instead of 0 when the tne-plugins script is missing
			environment: TNE_REPO, DEFAULTS, SETTINGS, ENSURE
		USAGE
		exit 0
		;;
	d) set -x ;;
	v) VERBOSE=true ;;
	n) DRY_RUN=true ;;
	f) FORCE=true ;;
	*)
		echo "no flag -$opt" >&2
		exit 2
		;;
	esac
done
shift $((OPTIND - 1))
log() { if $VERBOSE; then echo "$SCRIPTNAME: $*" >&2; fi; }
if [[ ! -f $ENSURE ]]; then
	echo "$SCRIPTNAME: $ENSURE not found; set TNE_REPO to your tne-plugins checkout. Nothing changed." >&2
	if $FORCE; then exit 1; fi
	exit 0
fi
if [[ ! -f $DEFAULTS ]]; then
	echo "$SCRIPTNAME: $DEFAULTS not found" >&2
	exit 1
fi
if $DRY_RUN; then
	# Work on a copy so the real settings.json stays untouched.
	tmp="$(mktemp -d)"
	trap 'rm -rf "$tmp"' EXIT
	if [[ -f $SETTINGS ]]; then cp "$SETTINGS" "$tmp/settings.json"; else echo '{}' >"$tmp/settings.json"; fi
	log "dry run against a copy of $SETTINGS"
	uv run "$ENSURE" --defaults "$DEFAULTS" --settings "$tmp/settings.json"
	exit 0
fi
log "appending $DEFAULTS to $SETTINGS"
uv run "$ENSURE" --defaults "$DEFAULTS" --settings "$SETTINGS"
