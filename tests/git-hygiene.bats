#!/usr/bin/env bats
# git-hygiene.bats -- dependabot-merge.sh policy and git-hygiene.sh dry-run, with gh stubbed (CI-safe)

bats_require_minimum_version 1.5.0

SRC_DIR="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"

setup() {
	STUB="$BATS_TEST_TMPDIR/bin"
	LOG="$BATS_TEST_TMPDIR/gh.log"
	mkdir -p "$STUB"
	: >"$LOG"
	cat >"$STUB/gh" <<EOF
#!/usr/bin/env bash
echo "\$*" >>"$LOG"
case "\$1 \$2" in
"pr list") printf '1\tchore(deps): bump a from 1.0.1 to 1.0.2\n2\tchore(deps): bump b from 1.0.0 to 1.1.0\n3\tchore(deps): bump c from 1.9.0 to 2.0.0\n4\tchore(deps): bump d from 1.0.0 to 1.0.1\n' ;;
"pr view") if [ "\$3" = 4 ]; then echo 1; else echo 0; fi ;;
esac
exit 0
EOF
	chmod +x "$STUB/gh"
	export PATH="$STUB:$PATH"
}

@test "both scripts print help" {
	run "$SRC_DIR/dependabot-merge.sh" -h
	[ "$status" -eq 0 ]
	run "$SRC_DIR/git-hygiene.sh" -h
	[ "$status" -eq 0 ]
}

@test "dependabot-merge dry run merges nothing" {
	run "$SRC_DIR/dependabot-merge.sh" -n org/r
	[ "$status" -eq 0 ]
	[[ "$output" == *"would merge #1 (patch)"* ]]
	run ! grep -q 'pr merge' "$LOG"
}

@test "dependabot-merge skips majors and failing checks" {
	run "$SRC_DIR/dependabot-merge.sh" -n org/r
	[[ "$output" == *"skip #3 (major)"* ]]
	[[ "$output" == *"skip #4 (failing checks)"* ]]
}

@test "dependabot-merge -f queues squash auto-merge, never admin" {
	run "$SRC_DIR/dependabot-merge.sh" -f org/r
	[ "$status" -eq 0 ]
	grep -q 'pr merge 1 --repo org/r --auto --squash' "$LOG"
	grep -q 'pr merge 2 --repo org/r --auto --squash' "$LOG"
	run ! grep -q 'pr merge 3' "$LOG"
	run ! grep -q -- '--admin' "$LOG"
	run ! grep -q -- '--force' "$LOG"
}

@test "dependabot-merge patch policy skips minor" {
	run "$SRC_DIR/dependabot-merge.sh" -n -p patch org/r
	[[ "$output" == *"skip #2 (minor)"* ]]
}

@test "git-hygiene rejects an unknown step" {
	run "$SRC_DIR/git-hygiene.sh" bogus
	[ "$status" -ne 0 ]
}

@test "git-hygiene pointers summary hides commit lines unless -v" {
	cat >"$STUB/bump-submodule-pointers.sh" <<'EOS'
#!/usr/bin/env bash
printf 'DRY RUN\nlib (lib) aaaa1111..bbbb2222 (2 commits)\n    bbbb222 feat: x\n    cccc333 fix: y\nsys (sys/x) aaaa1111..bbbb2222 ( commits)\n'
EOS
	chmod +x "$STUB/bump-submodule-pointers.sh"
	cp "$SRC_DIR/git-hygiene.sh" "$STUB/git-hygiene.sh"
	run "$STUB/git-hygiene.sh" -n pointers
	[[ "$output" == *"lib (lib)"* ]]
	[[ "$output" == *"2 submodule pointers behind"* ]]
	run ! grep -q 'feat: x' <<<"$output"
	run "$STUB/git-hygiene.sh" -n -v pointers
	[[ "$output" == *"feat: x"* ]]
}

# hooks step (r-cto-dev181): a repo with .pre-commit-config.yaml needs its git hooks installed

make_repo() {
	REPO="$BATS_TEST_TMPDIR/repo"
	git init -q "$REPO"
	git -C "$REPO" remote add origin https://github.com/tne-ai/hooks-test.git
	printf 'repos: []\n' >"$REPO/.pre-commit-config.yaml"
}

stub_pre_commit() {
	PCLOG="$BATS_TEST_TMPDIR/pre-commit.log"
	: >"$PCLOG"
	printf '#!/usr/bin/env bash\necho "$*" >>"%s"\n' "$PCLOG" >"$STUB/pre-commit"
	chmod +x "$STUB/pre-commit"
}

@test "git-hygiene hooks reports a missing hook and installs nothing in a dry run" {
	make_repo
	stub_pre_commit
	run "$SRC_DIR/git-hygiene.sh" -C "$REPO" hooks
	[ "$status" -eq 0 ]
	[[ "$output" == *"hooks-test: missing hooks: pre-commit"* ]]
	[ ! -s "$PCLOG" ]
}

@test "git-hygiene hooks -f runs pre-commit install for the missing hook" {
	make_repo
	stub_pre_commit
	run "$SRC_DIR/git-hygiene.sh" -f -C "$REPO" hooks
	[ "$status" -eq 0 ]
	grep -q 'install --hook-type pre-commit' "$PCLOG"
}

@test "git-hygiene hooks is clean when the hook is installed" {
	make_repo
	stub_pre_commit
	printf '#!/usr/bin/env bash\n# pre-commit hook\n' >"$REPO/.git/hooks/pre-commit"
	run "$SRC_DIR/git-hygiene.sh" -C "$REPO" hooks
	[[ "$output" == *"clean"* ]]
	[ ! -s "$PCLOG" ]
}

@test "git-hygiene hooks also wants commit-msg when the config uses it" {
	make_repo
	stub_pre_commit
	printf 'repos:\n  - repo: x\n    hooks:\n      - id: gitlint\n        stages: [commit-msg]\n' >"$REPO/.pre-commit-config.yaml"
	printf '#!/usr/bin/env bash\n# pre-commit hook\n' >"$REPO/.git/hooks/pre-commit"
	run "$SRC_DIR/git-hygiene.sh" -C "$REPO" hooks
	[[ "$output" == *"missing hooks: commit-msg"* ]]
}

@test "git-hygiene hooks skips a repo with no pre-commit config" {
	make_repo
	rm "$REPO/.pre-commit-config.yaml"
	run "$SRC_DIR/git-hygiene.sh" -C "$REPO" hooks
	[[ "$output" == *"clean"* ]]
}

@test "git-hygiene skips submodules under extern/" {
	umb="$BATS_TEST_TMPDIR/umb"
	mkdir -p "$umb" && git -C "$umb" init -q
	git -C "$umb" remote add origin https://github.com/tne-ai/umb-test.git
	printf '[submodule "extern/up"]\n\tpath = extern/up\n\turl = https://github.com/tne-ai/up.git\n[submodule "lib"]\n\tpath = lib\n\turl = https://github.com/tne-ai/lib.git\n' >"$umb/.gitmodules"
	run bash -c "source <(sed -n '/^owned_repos()/,/^}/p' '$BATS_TEST_DIRNAME/../git-hygiene.sh'); ROOT='$umb' ORGS='tne-ai'; owned_repos"
	[ "$status" -eq 0 ]
	[[ "$output" == *"tne-ai/lib"* ]]
	[[ "$output" != *"extern"* ]]
}
