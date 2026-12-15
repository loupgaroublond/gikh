+++
id = "0188"
title = "The name ביבליאָטעק is removed where it can be; English `bibliotek` where a name is needed (D-0143)"
status = "open"
waypoint = "W09"
kind = "chore"
priority = 3
owner = ""
depends_on = []
created = 2026-12-09T00:00:00Z
updated = 2026-12-14T00:00:00Z
evidence = []
closed_reason = ""
+++

## Acceptance criteria

The user's ruling of 2026-12-09 (D-0143). Noted only; not to be started before the user says so.

- A list of every place the name stands: the SwiftPM product and umbrella target in `Package.swift`, `Sources/ביבליאָטעק/`, the five `project.yml` files (`product: ביבליאָטעק`), the generator's output header, the documents, the canonical lexicon entry, tests and goldens.
- A proposal for each: removed, or renamed to `bibliotek`. Open points for the user: one link product named `bibliotek` or the apps naming their modules; what becomes of the canonical entry (only the user changes that file).
- No document tells a coder to import the layer.
- Locked files that change go through reviewed lock changes; every check that passed before passes after.

## Notes

`bibliotek/` (the configuration folder), `gikh bridge` and the flag `--bibliotek` already use the English spelling.

2026-12-14: the user ruled (D-0147 item 2): no umbrella; each wrapper module is its own product and each app's `project.yml` lists the modules its files import. The open point above is settled. May be started with the spelling pass when the build resumes.
