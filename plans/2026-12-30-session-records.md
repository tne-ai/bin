# Session records live in TNE-CONTEXT, saved through a worktree

## Problem

A long session ends with its task list, decisions and open PRs only in the chat and the TaskList, both of which a
compaction or a restart drops.

## Decision

Run the save-context skill at milestones. It writes progress, decisions and the active session block through
`cai-umb-write.py` in a fresh worktree, adds a dated task-records file, and ships them as one docs PR. The main
checkout is never written.

## Alternatives rejected

- Write to the main checkout: races with other sessions and trips the hook chain there.
- Rely on `claude --resume`: one machine, one transcript, deleted after 30 days.

## Consequences

Each save is a small PR that needs a review and a merge. The task-records file is a snapshot; the TaskList stays the
live source.
