+++
id = "0192"
title = "Release phase after W09: package Gikh; a fresh session installs it and builds the five apps from a spec"
status = "open"
waypoint = "W10"
kind = "feature"
priority = 2
owner = ""
depends_on = []
created = 2026-12-14T00:00:00Z
updated = 2026-12-14T00:00:00Z
evidence = []
closed_reason = ""
+++

## Acceptance criteria

The user's instruction of 2026-12-14 (D-0149). Starts when `w09-done` is tagged; filed under W10 only because the task format has no name for the new phase.

- The user chooses what the installable artifact is (open question; options were laid out in the session of 2026-12-14).
- A design for the phase with its exit checks, written like a waypoint's, before any packaging work.
- The acceptance run: a Claude session started in tmux in a separate directory, given a spec of the five example programs and the public install instructions only, installs the Gikh toolchain by a package install method, integrates it into the Swift build, and implements and builds the five programs. Evidence: its transcript, the built products, screenshots looked at before they are committed.

## Notes

Not started.
