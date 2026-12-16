+++
id = "0168"
title = "Fallback: a key-path component of a library member is written in English in Mode C"
status = "wontfix"
waypoint = "W11"
kind = "fallback"
priority = 2
owner = ""
depends_on = ["0156"]
created = 2026-12-02T07:55:00Z
updated = 2026-12-16T18:00:00Z
evidence = ["evidence/W11/wontfix/0168/repro.swift", "evidence/W11/wontfix/0168/run.txt", "evidence/W11/wontfix/0168/attempts.txt", "evidence/W11/wontfix/0168/README.md"]
closed_reason = "Behaviour proof under D-0172 item 3 (orchestrator ruling on finding F1 of evidence/W11/0229-report.md): the Yiddish key-path component compiles and is another key path (unequal, lookup misses, no MemoryLayout offset, other @Environment key path; run.txt, DIFFERENT: lines). The equal route (a generated static key-path constant plus a B→C rewrite) is not a rename, needs the root type of every key path (D-0171, task 0226) and fails where a literal converts to a function; follow-up task 0232."
+++

A key path cannot be inlined through a wrapper, so B→C writes the original's name inside a key-path literal (D-0127, fallback class `key-path`). Recorded as a bug, as the design doc requires for every fallback. Referenced by `fallbackTasks` in `bibliotek/config.yaml`.

## Acceptance criteria

- W11.1: Mode C has no English key-path component, or the task is `wontfix` with a minimal reproducer showing Yiddish is impossible there (a key path of a wrapper property is another key path).

## 2026-12-16 (from task 0229)

Behaviour proof in `evidence/W11/wontfix/0168/` (`repro.swift`, `run.txt`, README): the Yiddish component compiles and the key
paths are unequal, a dictionary lookup misses, `MemoryLayout.offset(of:)` is `nil`, the `@Environment` key path is another one
(`DIFFERENT:` lines, `-Onone` and `-O`). Left OPEN on purpose: `attempt-1-static-constant.swift` compiles and the key paths are
equal (a generated static constant plus a B→C rewrite of the literal; not a rename; fails where a literal is converted to a
function, `attempts.txt`). The orchestrator decides (`evidence/W11/0229-report.md` F1).
