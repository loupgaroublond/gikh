+++
id = "0072"
title = "gikh compile: relative paths after -- are resolved against its temporary directory"
status = "open"
waypoint = "W05"
kind = "bug"
priority = 1
owner = ""
depends_on = []
created = 2026-11-29T01:46:27Z
updated = 2026-11-29T01:46:27Z
evidence = []
closed_reason = ""
+++

From the W04 review (`evidence/W04/review.md`, S1). `gikh compile` runs swiftc with its temporary
directory as working directory and passes the arguments after `--` through unchanged, so
`gikh compile x.gikh -o out/x -- -I lib -L lib` fails with "no such module". Every check passes
absolute paths, so none sees it.

## Acceptance criteria

- swiftc runs in the caller's working directory; a locked test or check uses a relative `-I`; nothing is
  left in the working directory.
