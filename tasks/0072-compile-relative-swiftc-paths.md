+++
id = "0072"
title = "gikh compile: relative paths after -- are resolved against its temporary directory"
status = "done"
waypoint = "W05"
kind = "bug"
priority = 1
owner = "tests-w04-followups (sonnet) wrote the tests and checks; impl-w04-followups (opus) fixed the code"
depends_on = []
created = 2026-11-29T01:46:27Z
updated = 2026-11-29T02:12:13Z
evidence = ["evidence/W04/followups-tests-report.md", "evidence/W04/followups-implementation-report.md", "evidence/W04/followups-scripts-fix.md", "evidence/W04/review.md"]
closed_reason = "gikh compile runs the compiler in the caller's working directory; check W04.7 passes with relative -o, -I and -L and fails on a stray file; 287 tests pass (orchestrator re-ran them and both checks)"
+++

From the W04 review (`evidence/W04/review.md`, S1). `gikh compile` runs swiftc with its temporary
directory as working directory and passes the arguments after `--` through unchanged, so
`gikh compile x.gikh -o out/x -- -I lib -L lib` fails with "no such module". Every check passes
absolute paths, so none sees it.

## Acceptance criteria

- swiftc runs in the caller's working directory; a locked test or check uses a relative `-I`; nothing is
  left in the working directory.
