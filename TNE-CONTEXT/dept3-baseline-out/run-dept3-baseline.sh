#!/usr/bin/env bash
# Run p-cai-dept3-manage fixtures with ONE runner (main's, llm-cli router) over two skill trees.
# Full output is kept, unfiltered, one file per tree and run. Runs are sequential.
set -euo pipefail

WT=/Users/rich/ws/git/src/sys/tne-plugins/.worktree
RUNNER=$WT/dept3-baseline-37/plugins/tne/scripts/run_skill_fixtures.py
OUT=$WT/dept3-prerename-37/TNE-CONTEXT/dept3-baseline-out
SKILL=plugins/tne/skills/p-cai-dept3-manage
mkdir -p "$OUT"

for tree in dept3-baseline-37 dept3-prerename-37; do
	for i in 1 2 3; do
		echo "== $tree run $i"
		uv run --script "$RUNNER" "$WT/$tree/$SKILL" >"$OUT/$tree-run$i.txt" 2>&1 || true
	done
done
echo "DONE"
