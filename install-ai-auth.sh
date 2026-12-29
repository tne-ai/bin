#!/usr/bin/env bash
# vim: set noet ts=4 sw=4:
#
## Run OAuth / login flows for AI provider CLI tools.
##
## Run once per machine or after token expiry.
## NOT called from install-ai.sh — requires an interactive terminal for OAuth.
##
## Providers:
##   claude       — claude /login
##   claude-token — claude setup-token → 1Password "Claude Max Token - {ACCOUNT}"
##                  (subscription token for automation; r-cto-dev120-no-payg-automation)
##                  Loops over a collection of accounts (-a, comma-separated;
##                  default: $CLAUDE_TOKEN_ACCOUNTS from your .envrc) — prompts
##                  an interactive claude /login per account before minting.
##   claude-actions — push one account's 1Password token to the GitHub Actions secret
##                  CLAUDE_CODE_OAUTH_TOKEN on each repo in -r (opt-in, never part of
##                  "all"; needs repo-admin gh). Run claude-token first to mint/rotate.
##   kimi         — claude-code-proxy kimi auth login
##   gemini       — no auth flow; GEMINI_API_KEY is an API key, not an OAuth token.
##                  Get key from Google AI Studio → store in 1Password "Google Gemini API Key Prod"
##                  → field "api key". Inject via .envrc (op:// URI). No action here.
##   codex        — cliproxyapi -codex-login
##
## @author Rich Tong
## @returns 0 on success
#
set -ueo pipefail && SCRIPTNAME="$(basename "${BASH_SOURCE[0]}")"
SCRIPT_DIR=${SCRIPT_DIR:=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)}
DEBUGGING="${DEBUGGING:-false}"
VERBOSE="${VERBOSE:-false}"
FORCE="${FORCE:-false}"
export FLAGS="${FLAGS:-""}"

PROVIDER="${PROVIDER:-all}"
# Default collection of Claude Max accounts for -p claude-token (r-cto-dev120).
# Override with -a "email1,email2,..." to target a subset.
# Set CLAUDE_TOKEN_ACCOUNTS="a@example.com,b@example.com" in your .envrc (not in this repo).
DEFAULT_ACCOUNTS="${CLAUDE_TOKEN_ACCOUNTS:-}"
ACCOUNT="${ACCOUNT:-$DEFAULT_ACCOUNTS}"

# Repos that get the CLAUDE_CODE_OAUTH_TOKEN Actions secret (-p claude-actions).
CLAUDE_ACTIONS_REPOS="${CLAUDE_ACTIONS_REPOS:-tne-ai/tne-plugins}"
# Account (key of the 1Password item) whose token CI uses; first of ACCOUNT if unset.
CLAUDE_ACTIONS_ACCOUNT="${CLAUDE_ACTIONS_ACCOUNT:-}"
DRY_RUN="${DRY_RUN:-false}"

OPTIND=1
while getopts "hdvfnp:a:r:" opt; do
	case "$opt" in
	h)
		cat <<-EOF
			Run OAuth / login flows for AI provider CLI tools
			usage: $SCRIPTNAME [ flags ]
			flags:
			       -h help
			       -d $($DEBUGGING && echo "no ")debugging
			       -v $($VERBOSE && echo "not ")verbose
			       -f $($FORCE && echo "do not ")force re-auth even if token appears valid
			       -n $($DRY_RUN && echo "do not ")dry run (claude-actions: print, change nothing)
			       -p PROVIDER  provider to auth (default: all)
			                    one of: claude, claude-token, claude-actions, kimi, codex
			       -a ACCOUNTS  comma-separated account labels for claude-token
			                    (default: $DEFAULT_ACCOUNTS)
			                    each becomes its own 1Password item:
			                    "Claude Max Token - ACCOUNT"
			       -r REPOS     comma-separated owner/repo list for claude-actions
			                    (default: $CLAUDE_ACTIONS_REPOS)
			NOTE: This script requires an interactive terminal. It is NOT called
			      automatically from install-ai.sh — run it manually once per
			      machine or after token expiry.
			NOTE: Safe to run from inside an active Claude Code session — claude
			      invocations strip the session-identity env vars (CLAUDECODE etc)
			      so 'claude /login'/'claude setup-token' won't attach into the
			      parent session's debug UI instead of running OAuth.
			NOTE: claude-token loops over ACCOUNTS, prompting 'claude /login' for
			      each one before minting its token — every account requires its
			      own interactive OAuth sign-in.
		EOF
		exit 0
		;;
	d)
		DEBUGGING="$($DEBUGGING && echo false || echo true)"
		export DEBUGGING
		;&
	v)
		VERBOSE="$($VERBOSE && echo false || echo true)"
		export VERBOSE
		if $VERBOSE; then export FLAGS+=" -v "; fi
		;;
	f)
		FORCE="$($FORCE && echo false || echo true)"
		export FORCE
		;;
	n)
		DRY_RUN=true
		;;
	p)
		PROVIDER="$OPTARG"
		;;
	r)
		CLAUDE_ACTIONS_REPOS="$OPTARG"
		;;
	a)
		ACCOUNT="$OPTARG"
		;;
	*)
		echo "no flag -$opt"
		;;
	esac
done
shift $((OPTIND - 1))
# shellcheck disable=SC1091
if [[ -e "$SCRIPT_DIR/include.sh" ]]; then source "$SCRIPT_DIR/include.sh"; fi
source_lib lib-git.sh lib-mac.sh lib-install.sh lib-util.sh

# ── Helper: print a prominent step header ────────────────────────────────────
_auth_header() {
	echo ""
	echo "════════════════════════════════════════════════════════════════"
	echo "  $*"
	echo "════════════════════════════════════════════════════════════════"
}

# ── Helper: run claude un-nested from any active Claude Code session ────────
# When invoked from inside a running Claude Code session, CLAUDECODE and
# related session-identity env vars cause the `claude` binary to attach into
# the parent session's debug/session UI instead of running a clean OAuth
# flow (e.g. `claude /login`, `claude setup-token`). Strip them so `claude`
# always starts a fresh top-level process.
_claude_clean() {
	env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u CLAUDE_CODE_CHILD_SESSION \
		-u CLAUDE_CODE_ENTRYPOINT -u CLAUDE_CODE_EXECPATH -u AI_AGENT \
		claude "$@"
}

# ── claude /login ─────────────────────────────────────────────────────────────
if [[ "$PROVIDER" == "all" || "$PROVIDER" == "claude" ]]; then
	_auth_header "STEP: claude /login"
	echo "  This opens the Anthropic OAuth page in your browser."
	echo "  Sign in with your Anthropic account to authorise Claude Code."
	echo ""
	if command -v claude >/dev/null 2>&1; then
		_claude_clean /login
		log_verbose "claude /login complete"
	else
		log_warning "claude not found — install Claude Code first: https://claude.ai/download"
	fi
fi

# ── claude setup-token → 1Password (Claude Max subscription tokens) ─────────
# Per r-cto-dev120-no-payg-automation: automation (litellm OAuth passthrough, CI,
# watchdogs) must authenticate via CLAUDE_TOKEN (Max subscription), never
# ANTHROPIC_API_KEY (PAYG). Each Claude Max account gets its own long-lived
# token, stored as its own 1Password item (not one shared item) so tokens can
# be rotated/revoked per-account without touching the others.
# Item: 1Password "Claude Max Token - {ACCOUNT}" → field "credential".
if [[ "$PROVIDER" == "all" || "$PROVIDER" == "claude-token" ]]; then
	_auth_header "STEP: claude setup-token → 1Password (accounts: $ACCOUNT)"
	echo "  This mints a long-lived subscription token per account below, storing"
	echo "  each as its own 1Password item: Claude Max Token - {account}"
	echo "  Each account requires an interactive 'claude /login' sign-in first."
	echo ""
	if command -v claude >/dev/null 2>&1 && command -v op >/dev/null 2>&1; then
		[[ -n "$ACCOUNT" ]] || {
			echo "ERROR: no accounts: set CLAUDE_TOKEN_ACCOUNTS or pass -a" >&2
			exit 1
		}
		IFS=',' read -r -a _ACCOUNTS <<<"$ACCOUNT"
		for _ACCT in "${_ACCOUNTS[@]}"; do
			_ACCT="${_ACCT// /}"
			[[ -z "$_ACCT" ]] && continue
			_auth_header "  claude-token: $_ACCT"
			echo "  Sign in as $_ACCT (browser OAuth) — waiting on claude /login..."
			_claude_clean /login
			# 1Password op:// references allow only alphanumerics, - _ . and spaces: no em dash, no @.
			# Name by the local part of the account email (a@example.com -> a).
			_ITEM="Claude Max Token - ${_ACCT%%@*}"
			# Stream output to the terminal while capturing it: plain $(...) buffers, so the
			# interactive OAuth prompt never shows and the run looks hung.
			_tmp_out=$(mktemp)
			_claude_clean setup-token | tee "$_tmp_out" || true
			_TOKEN=$(grep -oE 'sk-ant-oat[A-Za-z0-9_-]+' "$_tmp_out" | tail -1)
			rm -f "$_tmp_out"
			unset _tmp_out
			_NOW=$(date -u +%Y-%m-%dT%H:%M:%SZ)
			_EXPIRES=$(date -u -v+1y +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date -u -d '+1 year' +%Y-%m-%dT%H:%M:%SZ)
			if [[ -n "$_TOKEN" ]]; then
				if op item get "$_ITEM" --vault DevOps >/dev/null 2>&1; then
					if op item edit "$_ITEM" --vault DevOps \
						credential="$_TOKEN" \
						"validFrom=$_NOW" \
						"expires=$_EXPIRES" >/dev/null 2>&1; then
						log_verbose "Claude Max token updated in 1Password: $_ITEM"
					else
						log_warning "Failed to update Claude Max token in 1Password: $_ITEM"
					fi
				else
					if op item create --category="API Credential" --title="$_ITEM" --vault DevOps \
						"username=$_ACCT" \
						credential="$_TOKEN" \
						"validFrom=$_NOW" \
						"expires=$_EXPIRES" \
						"env=CLAUDE_CODE_OAUTH_TOKEN" >/dev/null 2>&1; then
						log_verbose "Claude Max token created in 1Password: $_ITEM"
					else
						log_warning "Failed to store Claude Max token in 1Password item: $_ITEM"
						log_warning "Retrieve manually via: claude setup-token"
					fi
				fi
			else
				log_warning "claude setup-token produced no output for $_ACCT — token not stored"
				log_warning "Token must match pattern sk-ant-oat... — check 'claude setup-token' output"
			fi
			unset _TOKEN _NOW _EXPIRES
		done
		unset _ACCOUNTS _ACCT
	else
		log_warning "claude and/or op (1Password CLI) not found — cannot mint/store tokens."
		log_warning "Install: brew install 1password-cli, then run 'claude setup-token' manually per account"
		log_warning "and store via: op item create --category=\"API Credential\" --title=\"Claude Max Token - <account>\" --vault DevOps credential=<token>"
	fi
fi

# ── 1Password token → GitHub Actions secret (CLAUDE_CODE_OAUTH_TOKEN) ────────
# Opt-in only (never part of "all"): writes to GitHub. The token is read from the
# 1Password item that claude-token stored and piped straight into `gh secret set`;
# it is never printed or placed on a command line. Rotation of the token itself
# needs a browser, so run claude-token first, then this.
if [[ "$PROVIDER" == "claude-actions" ]]; then
	_auth_header "STEP: 1Password token → GitHub Actions secret (repos: $CLAUDE_ACTIONS_REPOS)"
	_CI_ACCT="${CLAUDE_ACTIONS_ACCOUNT:-${ACCOUNT%%,*}}"
	_CI_ACCT="${_CI_ACCT// /}"
	_CI_ITEM="Claude Max Token - ${_CI_ACCT%%@*}"
	if ! command -v op >/dev/null 2>&1 || ! command -v gh >/dev/null 2>&1; then
		log_warning "op (1Password CLI) and gh are both required — nothing changed"
	elif [[ -z "${OP_VAULT_DEVOPS:-}" ]]; then
		log_warning "OP_VAULT_DEVOPS is not set (put it in .envrc) — nothing changed"
	elif ! op item get "$_CI_ITEM" --vault "$OP_VAULT_DEVOPS" >/dev/null 2>&1; then
		log_warning "1Password item '$_CI_ITEM' not found — run: $SCRIPTNAME -p claude-token -a $_CI_ACCT"
	else
		IFS=',' read -r -a _REPOS <<<"$CLAUDE_ACTIONS_REPOS"
		for _REPO in "${_REPOS[@]}"; do
			_REPO="${_REPO// /}"
			[[ -z "$_REPO" ]] && continue
			if $DRY_RUN; then
				echo "  would set CLAUDE_CODE_OAUTH_TOKEN on $_REPO from '$_CI_ITEM'"
			elif op item get "$_CI_ITEM" --vault "$OP_VAULT_DEVOPS" --fields credential --reveal | gh secret set CLAUDE_CODE_OAUTH_TOKEN --repo "$_REPO"; then
				echo "  ✓ CLAUDE_CODE_OAUTH_TOKEN set on $_REPO (account: $_CI_ACCT)"
			else
				log_warning "could not set the secret on $_REPO (needs repo-admin gh access)"
			fi
		done
		unset _REPOS _REPO
	fi
	unset _CI_ACCT _CI_ITEM
fi

# ── claude-code-proxy kimi auth login ────────────────────────────────────────
if [[ "$PROVIDER" == "all" || "$PROVIDER" == "kimi" ]]; then
	_auth_header "STEP: claude-code-proxy kimi auth login"
	echo "  This authenticates the Kimi (Moonshot AI) provider."
	echo "  You may be prompted for an API key or OAuth flow."
	echo ""
	if command -v claude-code-proxy >/dev/null 2>&1; then
		claude-code-proxy kimi auth login
		log_verbose "claude-code-proxy kimi auth login complete"
	else
		log_warning "claude-code-proxy not found — install via: brew install raine/claude-code-proxy/claude-code-proxy"
	fi
fi

# ── cliproxyapi -codex-login (OpenAI Codex) ──────────────────────────────────
if [[ "$PROVIDER" == "all" || "$PROVIDER" == "codex" ]]; then
	_auth_header "STEP: cliproxyapi -codex-login  (OpenAI Codex)"
	echo "  This authenticates the OpenAI Codex provider."
	echo "  You will be prompted to sign in with your OpenAI account."
	echo ""
	if command -v cliproxyapi >/dev/null 2>&1; then
		cliproxyapi -codex-login
		log_verbose "cliproxyapi -codex-login complete"
		# Harden OAuth token files — cliproxyapi writes them 644 by default
		chmod 600 "$HOME/.cli-proxy-api"/*.json 2>/dev/null || true
	else
		log_warning "cliproxyapi not found — install via: brew install cliproxyapi"
	fi
fi

log_verbose "install-ai-auth.sh complete for provider: $PROVIDER"
