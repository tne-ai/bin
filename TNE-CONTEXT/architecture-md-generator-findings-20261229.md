# Who writes ARCHITECTURE.md (read-only findings, 2026-12-29)

- No script, hook or pre-commit stage in tne-plugins emits the "Extracted from `git log` on `SKILL.md`" table or the
  "Auto-generated ... Do not edit manually" footer. A search of code (py, sh, yaml) for the literal text finds nothing.
- The table files were committed in bulk by `8cc8919e45` (2026-06-23, #3274, "commit untracked artifacts - doc-gen
  outputs"). They are leftovers from an older generator that no longer exists in the repo; nothing regenerates them.
- Scale: 1832 of 1868 skill `ARCHITECTURE.md` files are this git-log table.
- Live generator: skill `cai-skill-doc1-generate` (LLM-driven). Phase 3 is supposed to write design intent
  (Design Decisions / Data Flow / Failure Modes / Ethos Compliance), per rule `r-cai-document93-skill-doc-set`.
- `scripts/cto-dev201-generate-skill-docs.py` and `scripts/cto-dev200-generate-readme.py` do not emit this table.
- Consequence for #76: for cto-dev11 the fix is just to replace the file by hand (and drop the footer). The wider
  question is the other 1831 files and whether a doctor check should flag the footer.
