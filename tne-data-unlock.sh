#!/usr/bin/env bash
# vim: set noet ts=4 sw=4:
#
## Unlock ~/ws/data (tne-ai/data) when its git-crypt paths are still encrypted.
##
## Called from the login-shell dotfiles (dot_bash_profile, dot_zprofile) and .envrc
## in place of the old inline `git-crypt status` + `git-crypt unlock` blocks.
##
## Why a script (r-cai-arch167):
##   - Locked state is read by grepping fin/ legal/ hr/ for the git-crypt file header
##     (any hit = locked; those dirs also hold plaintext files). No `git-crypt status`, which walks every file through the filter and took
##     20s+ (or hung) on a dirty repo.
##   - git-crypt calls run under timeout so a shell can never hang on startup.
##   - A key that is still an op:// reference is rejected up front (base64 -d of it
##     only produced a silent failure).
##   - Errors go to $XDG_CACHE_HOME/tne/data-unlock.log, not /dev/null.
##   - After a failure the next attempt is throttled (default 600s) so every new
##     login shell does not repeat a slow failing unlock. -f overrides.
##
## Exit: 0 unlocked (or nothing encrypted)  1 unlock failed  2 skipped (no key,
##       op:// key, no git-crypt, or no data repo)
##
## Dotfile usage:  tne-data-unlock.sh && export _TNE_DATA_UNLOCKED=1
##
## @author Rich Tong
## @returns 0 on success
#
set -uo pipefail && SCRIPTNAME="$(basename "${BASH_SOURCE[0]}")"
DEBUGGING="${DEBUGGING:-false}"
VERBOSE="${VERBOSE:-false}"
FORCE="${FORCE:-false}"
DRY_RUN="${DRY_RUN:-false}"
export FLAGS="${FLAGS:-""}"

DATA_DIR="${TNE_DATA:-$HOME/ws/data}"
UNLOCK_TIMEOUT="${UNLOCK_TIMEOUT:-60}"
RETRY_SECONDS="${RETRY_SECONDS:-600}"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/tne"
LOG="$CACHE_DIR/data-unlock.log"
STAMP="$CACHE_DIR/data-unlock.failed"
# Directories that .gitattributes encrypts (data classification = path, r-ciso97)
ENCRYPTED_DIRS=(fin legal hr)
# NUL 'GITCRYPT' NUL — the header git-crypt writes at the start of every encrypted file
MAGIC_RE='^.GITCRYPT'

OPTIND=1
while getopts "hdvnf" opt; do
	case "$opt" in
	h)
		cat <<-EOF
			Unlock ~/ws/data when its git-crypt paths are still encrypted
			usage: $SCRIPTNAME [ flags ]
			flags:
			       -h help
			       -d $($DEBUGGING && echo "no ")debugging
			       -v $($VERBOSE && echo "not ")verbose
			       -n $($DRY_RUN && echo "do not ")dry run (report state, do not unlock)
			       -f $($FORCE && echo "do not ")force: ignore the failed-attempt throttle
			exit: 0 unlocked  1 unlock failed  2 skipped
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
	n) DRY_RUN="$($DRY_RUN && echo false || echo true)" ;;
	f) FORCE="$($FORCE && echo false || echo true)" ;;
	*)
		echo "Unknown flag -$opt" >&2
		exit 1
		;;
	esac
done

say() { if $VERBOSE; then echo "$SCRIPTNAME: $*" >&2; fi; }
note() { mkdir -p "$CACHE_DIR" && printf '%s %s\n' "$(date '+%F %T')" "$*" >>"$LOG"; }

# timeout is GNU coreutils; macOS has it as gtimeout unless gnubin is on PATH
TIMEOUT_CMD=""
for c in timeout gtimeout; do
	if command -v "$c" >/dev/null 2>&1; then TIMEOUT_CMD="$c" && break; fi
done

# is_locked: 0 if a non-empty file under an encrypted dir still has the git-crypt header
is_locked() {
	local d
	for d in "${ENCRYPTED_DIRS[@]}"; do
		[[ -d "$DATA_DIR/$d" ]] || continue
		# One grep per dir, stops at the first hit. Not "first file found": these dirs also hold
		# plaintext files (4 of 43 in hr/), which would read as unlocked. '.' is the leading NUL.
		LC_ALL=C grep -rqaE "$MAGIC_RE" "$DATA_DIR/$d" 2>/dev/null && return 0
	done
	return 1
}

if [[ ! -d "$DATA_DIR/.git" && ! -f "$DATA_DIR/.git" ]]; then
	say "no data repo at $DATA_DIR"
	exit 2
fi
if ! command -v git-crypt >/dev/null 2>&1; then
	say "git-crypt not installed"
	exit 2
fi
if ! is_locked; then
	say "already unlocked"
	exit 0
fi

KEY="${TNE_DATA_SENSITIVE_GITCRYPT_KEY:-}"
if [[ -z "$KEY" || "$KEY" == op://* ]]; then
	say "locked, but TNE_DATA_SENSITIVE_GITCRYPT_KEY is unset or still an op:// reference (op inject did not run)"
	exit 2
fi
if $DRY_RUN; then
	echo "$SCRIPTNAME: locked; would unlock $DATA_DIR" >&2
	exit 1
fi

if ! $FORCE && [[ -f "$STAMP" ]]; then
	age=$(($(date +%s) - $(stat -c %Y "$STAMP" 2>/dev/null || stat -f %m "$STAMP" 2>/dev/null || echo 0)))
	if ((age < RETRY_SECONDS)); then
		say "last unlock failed ${age}s ago; retrying after ${RETRY_SECONDS}s (see $LOG, -f to force)"
		exit 1
	fi
fi

say "unlocking $DATA_DIR"
# git-crypt unlock takes a key FILE (no stdin, no -C): decode to a private temp file
# that is removed on every exit path, and run it from inside the repo.
keyfile=$(umask 077 && mktemp "${TMPDIR:-/tmp}/tne-data-key.XXXXXX") || {
	note "could not create a temp key file"
	exit 1
}
trap 'rm -f "$keyfile"' EXIT
if ! printf '%s' "$KEY" | base64 -d >"$keyfile" 2>/dev/null || [[ ! -s "$keyfile" ]]; then
	mkdir -p "$CACHE_DIR" && : >"$STAMP"
	note "TNE_DATA_SENSITIVE_GITCRYPT_KEY is not valid base64"
	echo "tne-data: unlock FAILED (key is not base64) — see $LOG" >&2
	exit 1
fi
err=$(cd "$DATA_DIR" && ${TIMEOUT_CMD:+$TIMEOUT_CMD "$UNLOCK_TIMEOUT"} git-crypt unlock "$keyfile" 2>&1)
rc=$?
if ((rc == 0)) && ! is_locked; then
	rm -f "$STAMP"
	note "unlocked $DATA_DIR"
	echo "tne-data: unlocked (sensitive)" >&2
	exit 0
fi
mkdir -p "$CACHE_DIR" && : >"$STAMP"
note "unlock failed rc=$rc: ${err:-no output} (a dirty working tree also makes git-crypt unlock refuse)"
echo "tne-data: unlock FAILED (rc=$rc) — see $LOG" >&2
exit 1
