+++
id = "0236"
title = "Follow-ups of the review of the two GUI lock changes (0224 tuning, 0234 hover)"
status = "open"
waypoint = "W10"
kind = "chore"
priority = 3
owner = ""
depends_on = []
created = 2026-12-16T21:00:00Z
updated = 2026-12-16T21:00:00Z
evidence = []
closed_reason = ""
+++

From `evidence/W10/gui-lock-changes-review.md` section 5, none blocking.

## Acceptance criteria

- F1: a width-independent folder expansion: add `AXHeading` to `buttonRoles` in `ui.swift` and use `ui_do click-button "$FOLDER"` in `check-w10.sh` (after F5's check on swiftdata).
- F2: list `hover` in `check-9.sh`'s header and `docs/w09-test-plan.md`; `docs/w10-test-plan.md` W10.4 still says `key right`.
- F3: `texts_hold` is satisfied by the sidebar's own rows; read the pane header's static text instead.
- F4: park the pointer outside the window before GUI checks.
- F5: build swiftdata and replay its step file with the heading listing before F1.
- F6: `Hide Sidebar` (English) in the viewer's texts listing (app side, task 0224 defect 5).
