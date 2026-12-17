# Task 0224 (tag row): independent review

Reviewer: rev-sd-tag (wrote none of the change). Chain reviewed: `xkmpmpnm`, `qltusrtk`, `qnkztssk`.
Read: `report.md`, `original-edit.patch`, `proposed-lock-change/`, `../screens-report.md` (row 04), D-0185, D-0180,
D-0164, the handover's test-locking section, `CLAUDE.md`.

## 1. The edit of the English original

`diff -r <tsdtag>/mode-a-swiftdata-backup/ .mode-a/swiftdata/`: exactly one line differs, `Sources/ContentView.swift:24`,
the same as `original-edit.patch`:

```
-row(for: .taggedWith(tag.name)).badge(tag.books.count)
+row(for: .taggedWith(tag.name)).badge(tag.books.count).tag(LibraryFilter.taggedWith(tag.name))
```

The defect (screens-report row 04): `row(for:)` applies `.tag(rowFilter)` inside, and the `.badge` after it makes
the row lose its tag, so `List(selection: $filter)` never selects a tag row. One modifier after the badge restores
the tag; the other two rows and `row(for:)` stay as they were. The explicit `LibraryFilter.` is needed (`tag(_:)` is
generic, `.taggedWith` alone would not infer). `includeOptional` defaults to true, so a `LibraryFilter` tag selects
in a `LibraryFilter?` binding. Smallest fix: yes. The inner `.tag` stays (now redundant for tag rows, harmless; removing
it would be a larger edit).

## 2. The Yiddish source

Regenerated the house way (`scripts/examples/check-3.sh`: a directory copy of `Examples/swiftdata/לעקסיקאן.yaml` as
`--project`), from the worktree root, into scratch:
`gikh to-yiddish .mode-a/swiftdata/Sources -o <scratch>/b --project <scratch>/proj --module Library` →
`10 files, 0 names stay English; untranslated words: none`; `gikh fmt` exit 0; the dictionary copy unchanged.
`diff -r <scratch>/b Examples/swiftdata/Sources`: identical. ContentView.gikh holds no isolated (`⁦`) English name;
its only Latin letters are SF Symbol names inside string literals (`book.closed`, `chart.bar`, `plus`), as before.
`jj diff --from attempt-003 -- Examples`: `ContentView.gikh` one line, plus `mode-a.sha256` one line; nothing else.

(A first attempt passed the yaml file itself as `--project`; the tool then ignored the dictionary and left 11
`reading` names English. My error, not the change's: `--project` takes a directory.)

## 3. The proposed re-pin (three locked files)

Six changed lines, each from the edit alone:
- `sources.sha256`: `ContentView.swift` e165f790… → c21f18a8…, which is `shasum -a 256` of the edited original
  (recomputed); the other seven lines unchanged.
- `scan.table.txt` and `scan.yaml`: `SwiftUI.View tag(_:includeOptional:)` uses 5 → 6: the edit adds exactly one
  `.tag(...)` call. No row added or removed; `scan.diff` unchanged.

No locked check gets weaker: the goldens still pin every row byte for byte; only a count and a hash move to the values
the edited original produces. Same kind of change as D-0185 (viewer).

Runs (foreground, each under a 15-minute process-group-kill wrapper, `NO_COLOR=1 GIKH_MODE_A_DIR=<main>/.mode-a`, one at
a time; the shell moved the four-check batch to the background after 600 s while W09d.12 ran; it ran to its end, no
other run overlapped):

Without the patch:
```
FAIL W08.1 gikh scan on the Mode A source of each of the five example apps prints the pinned table, yaml and diff goldens byte for byte, and the yaml loads as a selection — Mode A sources of swiftdata changed since the goldens were made: regenerate them (scripts/w08-goldens.sh) in a reviewed lock change
```
With the patch applied in the working copy:
```
PASS W08.1 gikh scan on the Mode A source of each of the five example apps prints the pinned table, yaml and diff goldens byte for byte, and the yaml loads as a selection
PASS W09d.3 gikh to-english of Examples/swiftdata reproduces the Mode A originals byte for byte (mode-a.sha256), and to-yiddish plus fmt of that gives the committed .gikh files back
PASS W09d.7 xcodebuild with warnings as errors builds the Yiddish .app from Examples/swiftdata's .gikh files, and the generated Mode C is gikh to-hybrid's
PASS W09d.12 every protocol requirement of Examples/swiftdata is witnessed in Mode C by the declaration that witnesses it in Mode A, never by a protocol extension's default
```
In every patched run LOCK, LOCK-PINNED and LOCK-AFTER FAIL with `lock: 6 problem(s)`, naming only the three files
above (`locked file changed without a manifest update`): expected for an uncommitted pin. Then `jj restore Tests`;
`jj diff` empty.

## 4. The unlocked pins

`Examples/swiftdata/mode-a.sha256` equals the recomputed `shasum -a 256` of all eight `.mode-a/swiftdata/Sources/*.swift`
(only the ContentView line changed), and `evidence/W09/swiftdata/mode-a-sources.sha256` is byte-equal to it (`cmp`).
Right.

## Findings

None blocking (D-0164). Not run, as briefed (screen locked): W09d.2 (rebuilt), W09d.8, W09d.9; until W09d.2 runs, its
evidence shows the pre-edit original, as the report says.

VERDICT: APPROVE
