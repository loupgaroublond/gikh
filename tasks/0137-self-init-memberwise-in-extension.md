+++
id = "0137"
title = "self.init(…) inside an extension initializer is not recognised as a memberwise call"
status = "open"
waypoint = "W09"
kind = "bug"
priority = 2
owner = ""
depends_on = ["0134"]
created = 2026-12-01T04:20:00Z
updated = 2026-12-01T04:20:00Z
evidence = ["evidence/W09/0134-tests-report.md"]
closed_reason = ""
+++

## Acceptance criteria

Found by the tests author of task 0134, not tested yet. `self.init(id: …, name: …)` inside an
initializer in an extension is the usual way to reach the memberwise initializer, and Mode C does
not treat it as a memberwise call, so the Yiddish labels stay and the file does not compile
(loud, not silent).

- Tests first: `self.init(…)` and `Self.init(…)`/`.init(…)` forms that resolve to the memberwise
  initializer get the labels of the stored properties; the forms that resolve to another
  initializer keep theirs.
- Check whether any example app uses the idiom; if one does, this is priority 1.
