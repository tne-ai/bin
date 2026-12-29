# Album equivalence by model, checked by script

## Problem

The dedupe keeps a delisted track only when another copy of the same song exists. "Same
song" includes the album, and album names differ by edition: "Rumours" and "Rumours (Deluxe
Edition)" are one record, "Rumours Live" and "Tusk" are not. Rigid rules (strip words in
brackets, compare after a dash) break on cases such as "Greatest Hits" against "Greatest
Hits II", where the only difference is the part that matters.

## Decision

Follow r-cto-dev213-code-or-ai: ask the script first, ask a model when the script cannot be
sure, and check the model with a script.

- The script decides: equal after case, punctuation and a leading "The" is the same; no word
  of three letters or more and no digit in common is different.
- A model decides the rest, one pair per call, through `ai_ask_json` (`lib` PR 181) on the
  subscription login, never pay-as-you-go (r-cto-dev184-oauth-not-payg). Model and prompt are
  config in `remove-music-duplicates.yaml` under `album_judge:` (r-cto-dev123).
- Any doubt, error or unreadable answer is "different". The dedupe then keeps the entry, which
  is the safe side: a wrong "same" can delete a track, a wrong "different" only keeps one.
- Answers are cached by artist and the two album names, so a rerun asks nothing.
- The judge only answers the album question. The delete rules and the check that the other
  copy plays are unchanged.

## Alternatives

- Rigid rules only: rejected, see the problem.
- A model for every pair: slower and costs more for pairs a script gets right.
- Fuzzy string distance: "Greatest Hits" and "Greatest Hits II" are close and different.

## Check

`album-judge-eval.tsv` has 20 pairs with expected verdicts. `apple-music-album-judge.sh -e`
runs them against the live model and exits 1 on a miss. It is not in CI because it needs the
login and the network. The bats tests use a stub model and cover the script decisions, the
cache, `-f`, `-n`, failure meaning "different" and the full list being read.

First live result: 20 of 20 as expected. On the 76 WARN rows of the 2026-12-28 dry run it
judged 48 album pairs: 33 decided by the script, 15 by the model.
