+++
id = "0136"
title = "W09 UI helper: the hit test misses a click-taking window with no accessibility tree; two smaller points; what is untested on screen"
status = "open"
waypoint = "W09"
kind = "bug"
priority = 2
owner = ""
depends_on = []
created = 2026-12-01T04:10:00Z
updated = 2026-12-01T04:10:00Z
evidence = ["evidence/W09/checks-rereview.md", "evidence/W09/checks-report.md"]
closed_reason = ""
+++

## Acceptance criteria

From the third look in `evidence/W09/checks-rereview.md`. The helper is locked, so each change is
a reviewed lock change.

- T1 (should fix): the Accessibility hit test is not a strict guarantee that no event lands
  outside the app's own window: a click-taking window of another app with no accessibility
  tree, floating above normal windows, is missed. Also refuse when another process's window at
  layers 1 to 19 covers the point.
- T2 (note): `click-row` matches a substring, so a short text can click the wrong element inside
  the app. Decide: exact match, or keep and say so.
- T3 (note): on rows without a sheet the image size is not checked against the window.
- Still untested on a screen: the file-panel case and the viewer without a document
  (QUESTIONS.md I7), a refusal because another app is in front, the viewer's step loop, and
  every GUI check on a Yiddish build (needs the converted apps).
