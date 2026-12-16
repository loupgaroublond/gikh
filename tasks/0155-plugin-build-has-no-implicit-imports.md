+++
id = "0155"
title = "The build plugin adds no implicit imports: a .gikh file without an import does not see the Yiddish standard names"
status = "done"
waypoint = "W09"
kind = "bug"
priority = 1
owner = "impl-0146"
depends_on = []
created = 2026-12-02T05:50:00Z
updated = 2026-12-16T16:00:00Z
evidence = ["evidence/W09/0146-0155-impl-report.md", "evidence/W09/review-28-0146-0151-0163.md", "evidence/W09/0146-merged-checks.log"]
closed_reason = "D-0129: the build plugin gets the implicit imports and the anchors; W09.1, W09d.7, W09e.7 pass; review 28 agrees"
+++

## Acceptance criteria

With task 0152 fixed, check W09e.7 fails to compile `Examples/viewer/Sources/SyntaxHighlighter.gikh`:
`cannot find type '״בול' in scope` and the like, 58 errors, plus one that follows from them in
`SourceTextView.gikh`. The file has no `import` (the standard library only, on purpose: it is
tried apart from the app in W10.3). The plugin's output directory holds one `.swift` and one
`.gikhmap` per source and no `_GikhImplicitImports.swift`; `gikh compile` and check W09.0 add
that file with `gikh implicit-imports`. The other four apps do not show it because every file of
theirs imports something.

- Tests first: a package or project built through GikhPlugin whose only `.gikh` file has no
  import and uses a Yiddish standard name fails to build today and builds after the fix (the W04
  fixtures show how plugin builds are tested).
- The plugin's build gets the same implicit imports as `gikh compile` (one mechanism, not two),
  declared as an output so that SwiftPM and Xcode both compile it; this is also where D-0120's
  anchors go, so do the two together or in an order that does not undo the other.
- W09e.7 gets past this point; W04's plugin checks still pass.

## Notes

2026-12-02: corrected by the tests author (D-0122): under SwiftPM the plugin already adds the implicit imports; the gap is under Xcode, where the plugin cannot see that the target uses the library. Tests locked with task 0146; check W09.1 parts A and B.

2026-12-02T11:25:00Z: implemented and merged (D-0129); W09.1, W09d.7 and W09e.7 pass in the lane's run; independent review is task 0170.

2026-12-16: closed by the W12 close-out (`evidence/W12/closeout-report.md`). Criteria: tests first (D-0122, 23 tests with 0146); the plugin's build gets the same implicit imports as gikh compile, declared as an output; W09e.7 gets past this point and W04's plugin checks pass: `evidence/W09/0146-merged-checks.log:17` `PASS W09.1`, `:13` `PASS W09e.7`, `:9` `PASS W09d.7`; `evidence/W09/0146-0155-impl-report.md`. Review: `evidence/W09/review-28-0146-0151-0163.md:320` (change 1, anchors and implicit imports, agrees; follow-up F7 is in tasks 0180 to 0182).
