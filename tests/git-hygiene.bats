#!/usr/bin/env bats
# git-hygiene.bats -- github-sweep.sh policy and git-hygiene.sh dry-run, with gh stubbed (CI-safe)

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
	run "$SRC_DIR/github-sweep.sh" -h
	[ "$status" -eq 0 ]
	run "$SRC_DIR/git-hygiene.sh" -h
	[ "$status" -eq 0 ]
}

@test "github-sweep prs dry run merges nothing" {
	run "$SRC_DIR/github-sweep.sh" -n org/r
	[ "$status" -eq 0 ]
	[[ "$output" == *"would merge #1 (patch)"* ]]
	run ! grep -q 'pr merge' "$LOG"
}

@test "github-sweep prs skips majors and failing checks" {
	run "$SRC_DIR/github-sweep.sh" -n org/r
	[[ "$output" == *"skip #3 (major)"* ]]
	[[ "$output" == *"skip #4 (failing checks)"* ]]
}

@test "github-sweep prs -f queues squash auto-merge, never admin" {
	run "$SRC_DIR/github-sweep.sh" -f org/r
	[ "$status" -eq 0 ]
	grep -q 'pr merge 1 --repo org/r --auto --squash' "$LOG"
	grep -q 'pr merge 2 --repo org/r --auto --squash' "$LOG"
	run ! grep -q 'pr merge 3' "$LOG"
	run ! grep -q -- '--admin' "$LOG"
	run ! grep -q -- '--force' "$LOG"
}

@test "github-sweep prs patch policy skips minor" {
	run "$SRC_DIR/github-sweep.sh" -n -m patch org/r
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

@test "github-sweep branches deletes merged and closed-with-pull-ref, reports the rest" {
	cat >"$STUB/gh" <<EOS
#!/usr/bin/env bash
echo "\$*" >>"$LOG"
case "\$*" in
"api repos/org/r --jq .default_branch") echo main ;;
"api --paginate repos/org/r/branches"*) printf 'main\tm0\nmerged-b\ts1\nclosed-ok\ts2\nclosed-gone\ts3\nlater\ts5\n' ;;
"pr list"*) printf 'merged-b\tMERGED\t5\ts1\nclosed-ok\tCLOSED\t7\ts2\nclosed-gone\tCLOSED\t8\ts3\nlater\tCLOSED\t9\told\n' ;;
"api repos/org/r/git/ref/pull/7/head"*) echo s2 ;;
"api repos/org/r/git/ref/pull/8/head"*) echo other ;;
*compare*) echo 3 ;;
esac
exit 0
EOS
	run "$SRC_DIR/github-sweep.sh" -n -o branches org/r
	[ "$status" -eq 0 ]
	[[ "$output" == *"would delete merged-b (merged in #5)"* ]]
	[[ "$output" == *"would delete closed-ok (PR #7 closed, kept at refs/pull/7/head)"* ]]
	[[ "$output" != *"would delete closed-gone"* ]]
	[[ "$output" == *"REVIEW later"* ]]
	run ! grep -q 'DELETE\|pr close' "$LOG"
}

@test "github-sweep branches rejects non-numeric days" {
	run "$SRC_DIR/github-sweep.sh" -s abc org/r
	[ "$status" -eq 2 ]
}

@test "github-sweep -P opens a draft PR for new files, opens and closes superseded, skips other authors" {
	cat >"$STUB/gh" <<EOS
#!/usr/bin/env bash
echo "\$*" >>"$LOG"
case "\$*" in
"api repos/org/r --jq .default_branch") echo main ;;
"api --paginate repos/org/r/branches"*) printf 'main\tm0\nmine-new\ta1\nmine-old\ta2\ntheirs\ta3\n' ;;
"pr list"*) ;;
"pr create"*) echo https://github.com/org/r/pull/50 ;;
*"compare/main...theirs"*) echo 2 ;;
*"compare/main...mine-"*ahead_by*) echo 2 ;;
*"compare/main...mine-new"*length*) echo 1 ;;
*"compare/main...mine-new"*select*) echo new.txt ;;
*"compare/main...mine-old"*length*) echo 1 ;;
*"compare/main...mine-old"*select*) echo old.txt ;;
*contents/new.txt*) exit 1 ;;
*contents/old.txt*) echo '{}' ;;
*commits/mine-*author.name*) echo "Rich Tong" ;;
*commits/theirs*author.name*) echo "Someone Else" ;;
*committer.date*) echo 2026-12-20T00:00:00Z ;;
*commits/*message*) echo "feat: a title" ;;
esac
exit 0
EOS
	run "$SRC_DIR/github-sweep.sh" -n -o branches -P 'Rich Tong' org/r
	[ "$status" -eq 0 ]
	[[ "$output" == *"DRAFT PR for mine-new"* ]]
	[[ "$output" == *"SUPERSEDED mine-old"* ]]
	run ! grep -q 'pr create' "$LOG"
	run "$SRC_DIR/github-sweep.sh" -f -o branches -P 'Rich Tong' org/r
	[ "$status" -eq 0 ]
	grep -q 'pr create .*--head mine-new .*--draft' "$LOG"
	grep -q 'pr create .*--head mine-old' "$LOG"
	grep -q 'pr close' "$LOG"
	run ! grep -q 'head theirs' "$LOG"
}
