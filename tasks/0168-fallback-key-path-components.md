+++
id = "0168"
title = "Fallback: a key-path component of a library member is written in English in Mode C"
status = "open"
waypoint = "W11"
kind = "fallback"
priority = 2
owner = ""
depends_on = ["0156"]
created = 2026-12-02T07:55:00Z
updated = 2026-12-02T07:55:00Z
evidence = ["evidence/W09/0156-tests-report.md"]
closed_reason = ""
+++

A key path cannot be inlined through a wrapper, so B→C writes the original's name inside a key-path literal (D-0127, fallback class `key-path`). Recorded as a bug, as the design doc requires for every fallback. Referenced by `fallbackTasks` in `bibliotek/config.yaml`.

## Acceptance criteria

- W11.1: Mode C has no English key-path component, or the task is `wontfix` with a minimal reproducer showing Yiddish is impossible there (a key path of a wrapper property is another key path).
