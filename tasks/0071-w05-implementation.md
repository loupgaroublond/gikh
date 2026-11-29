+++
id = "0071"
title = "W05 implementation: fmt, the annotator, verify, C-to-B, the spelling table, the build-form check"
status = "in_progress"
waypoint = "W05"
kind = "feature"
priority = 0
owner = "impl-w05 (opus)"
depends_on = ["0067", "0046"]
created = 2026-11-29T01:42:58Z
updated = 2026-11-29T02:20:30Z
evidence = []
closed_reason = ""
+++

Implement `docs/fmt-and-verify.md` against the 46 held tests, in jj workspace `.worktrees/w05-impl`,
stacked on the held W05 tests. Started while W04 is under review; nothing of W05 joins the branch
before the W04 review is in (D-0034). Includes a proposed lock change: the six spike `.gikh` files
replaced by their `gikh fmt` output, to be judged by an independent reviewer.

## Acceptance criteria

- 321 tests pass; W05.1–W05.6 and W05.8 pass; every earlier non-GUI check still passes; byte-exact
  comparisons throughout.

Merged at `a753727`: 333 tests pass on the merged tree (the orchestrator re-ran them); the compiled spelling
table was regenerated after the merge because 11 lexicon words had landed meanwhile, and the six spike files
are still byte-identical to `gikh fmt` output under it. The lock change for the spike files was reviewed
(D-0042). Closes when every non-GUI check has passed on the merged tree.
