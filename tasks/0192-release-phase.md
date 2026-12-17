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

- The artifact (the user, D-0150): a Swift package (build plugin, wrapper modules) and a `gikh` command by Homebrew, from one release; a version difference between the two warns at most; only the tool is published, not the example apps or the viewer.
- The session under test generates its Xcode projects with a command-line generator (XcodeGen, as the example apps here do) as one of its preparations.
- A design for the phase with its exit checks, written like a waypoint's, before any packaging work.
- The acceptance run: a Claude session started in tmux in a separate directory, given a spec of the five example programs and the public install instructions only, installs the Gikh toolchain by a package install method, integrates it into the Swift build, and implements and builds the five programs. Evidence: its transcript, the built products, screenshots looked at before they are committed.

## Notes

Not started.

2026-12-16: ready to publish, not published (D-0194). WR.1 to WR.7 pass on commit c1fdb230; `docs/publish-runbook.md` has the steps; `docs/known-issues.md` the notes. Open: the user's names for the repository and the tap, the version, the go.
