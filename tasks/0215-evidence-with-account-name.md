+++
id = "0215"
title = "Committed evidence files hold the home path with the account name"
status = "wontfix"
waypoint = "W10"
kind = "chore"
priority = 2
owner = ""
depends_on = []
created = 2026-12-16T00:00:00Z
updated = 2026-12-16T00:00:00Z
evidence = ["evidence/WR/review.md"]
closed_reason = "the user, 2026-12-16: the account name in a home path is fine; the files stay, nothing is scrubbed or rewritten"
+++

## Acceptance criteria

- The release review counted 174 files under `evidence/` with an absolute home path. They are already public.
- Scrub them in a commit (replace the home path by `~`), and add a check that refuses new ones.
- Removing them from history needs the user's word (a rewrite of `attempt-003`).

## Notes

D-0163.
