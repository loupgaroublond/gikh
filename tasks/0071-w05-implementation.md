+++
id = "0071"
title = "W05 implementation: fmt, the annotator, verify, C-to-B, the spelling table, the build-form check"
status = "done"
waypoint = "W05"
kind = "feature"
priority = 0
owner = "impl-w05 (opus)"
depends_on = ["0067", "0046"]
created = 2026-11-29T01:42:58Z
updated = 2026-11-29T02:32:01Z
evidence = ["evidence/W05/implementation-report.md", "evidence/W05/check-non-gui.log", "evidence/W00/review-10-d0042.md"]
closed_reason = "Implemented against the 46 locked tests and merged at a753727: 333 tests pass; every check except the three GUI ones passes on the merged tree at 6e4243a (56 of 56 plus the four lock lines), run by the orchestrator. The lock change for the six spike files was reviewed (D-0042). Review: task 0081"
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
