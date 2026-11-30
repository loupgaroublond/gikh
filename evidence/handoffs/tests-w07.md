# Handoff: tests-w07 (author of the W07 tests, check W07.8 and their lock changes)

This file is for whoever writes or changes W07 tests next. It holds only what the reports and `DECISIONS.md` do not
say. For the full picture, read these reports, in order:
- `evidence/W07/tests-report.md` and `tests-amendment-report.md`;
- `0105-tests-report.md` and `0108-tests-report.md`;
- `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/t0108/lockchange/{README,corrections-report}.md`. These are scratch
  files and may disappear; what matters from them is restated below.

## Map of what I wrote

**Suites, one per decision:**

| Suites | Decision | Fixtures |
|---|---|---|
| `W07_0` … `W07_7` | the original plan, task 0045 | `Tests/Fixtures/W07/` (Kit, pile, lexicon, expected/) |
| `W07_8_*` | task 0105 (D-0057, D-0058) | `review/` |
| `W07_9_*` | task 0108 (D-0061) | `review2/` |
| `W07_6_BToC` | the deferred dictionary-5 test | none of its own |

Each fixture directory has its own `config.yaml`, `selection.yaml` and a real `Kit.swiftinterface`, and `review/`
and `review2/` each have their own `lexicon/`.

**Helpers:**
- `W07Support.swift`: `fp` overloads, the standard run, `expectW07Bytes`.
- `W07ReviewSupport.swift`: the `review/` runs, plus a text reader of generated files that splits blocks at empty
  lines.
- `W07Review2Support.swift`: the `review2/` runs.

**Fixture provenance:**
- Every `.swiftinterface` is real `swiftc 6.4.2 -emit-module-interface` output of the `Kit.swift` (or `Cell.swift`)
  beside it. The exceptions are written by hand and say so in their config comment: `review/ownership/Kit-second`,
  `review2/mode/{swiftversion,none}`, `review2/mode/clang/Cell`.
- To change a fixture, edit the `.swift`, rerun swiftc, and copy. Never hand-edit an interface you claim is real.
- The scripts that wrote the plan-derived fixtures (`gen.py`, `mkfx.py`, `mkfx2.py`) lived in the job's tmp
  directory. Their output is what is locked.

**Check W07.8** (`scripts/checks/W07.8.sh` plus `Spikes/bibliotek-calls/`):
- step 1: templates resolved from the manifest;
- step 2: English calls, Yiddish calls and class statics;
- step 3: the sweep;
- step 4: the mirror scanner (`mirror.py`, embedded);
- step 5: the Sendable and ranking probes;
- step 6: the `-dump-ast` comparison of English code.

Templates use `{{T ns Type}}`, `{{N ns sig}}` and `{{L ns sig index}}` tokens. A literal `{{` anywhere in a template,
even in a comment, breaks the resolver.

## Traps I fell into, and dead ends

- **The file tools turn `\uXXXX` (four hex digits, no braces) into the character.** Write `\u{…}` in Swift. When a
  Python script writes the files, check with `grep '\\u[0-9A-F]'`.
- **Name clashes across suites.** `W05Support` defines a global `expectBytes` with the same signature, so mine is
  `expectW07Bytes`. Any new global helper can collide with another waypoint's support file: prefix it.
- **`W07ReviewSupport.declarationLineIndex` (locked) does not match `init<S>(`.** `W07_9_Mirror` has its own copy
  for that reason. Do not "fix" the locked one.
- **Exhaustive `switch` over `BibliotekError` in the locked `W07Support.fp`.** A new error case does not compile.
  Reuse an existing case (the 0085 pattern), as `notAWrapperForm` was reused for a repeated declaration.
- **SwiftPM's build system stops reporting errors after the first failing frontend job.** That is why English and
  Yiddish calls are separate targets (`englishcalls`, `calls`, `classstatics`); split again for any new class of
  call. **`swiftc -dump-ast` writes to stdout for one file and to stderr for several**, so capture both.
- **A `@_transparent` class-static wrapper reading `Self.` compiles under `-typecheck` and crashes in code
  generation** (D-0058). Probes must compile with `-c` or build, never only type-check.
- **Running two W07 checks at once on this machine gave a spurious "built with a warning".** Run them one at a time
  (task 0112 is about this).
- **Placement of `@_disfavoredOverload` on its own line shifts the line numbers** that locked tests use (W07_3,
  W07_4). That is why it sits on the declaration line.
- **My first sweep regex required `@_transparent` at the start of the line.** It went vacuous once the attribute led
  the line (review 14). Every scanner needs a floor on its own counts.
- **`split_top` once treated the `>` of `->` as a closing bracket** (review 15). Any new parameter splitter must
  handle `->`, nested generics and closures.

## What I suspect is weak or wrong

- **H2 (task 0106) is a real bug in my reachability rule, in the tests and in `mirror.py`.**
  - A last `@autoclosure` parameter is not a trailing closure, but `is_function` strips attributes first, so
    `default: @autoclosure () -> Value` counts as one.
  - `W07_9_Mirror` has no autoclosure case. Add one (expected: without the attribute) together with the generator
    fix, and change `is_function` in step 4 by a lock change.
- **`mirror.py` matches originals by text.** The key is type, name, labels, normalised types, `where` requirements
  and result; for a property, type and name.
  - Its interface parser tracks the context type only coarsely: a nested type's closing brace does not restore the
    outer context.
  - It handles `#if` duplicates only by key equality.
  - It gave exactly 62/62 with no false positive on SDK 27.2. A new SDK may break it loudly ("attribute without
    reason").
  - Do not trust counts built by (type, name, labels) alone: I measured 35/68 instead of 22/62.
- **The 22-class assertion in step 4 is weak.** It only fires when every overload read is disfavored. The real
  22 are overloads of symbols that keep other wrapped overloads, so the manifest lists none of them (D-0065 says
  it must). Once the manifest records them, assert against that list.
- **Clang parts are never read by `mirror.py`** (they are synthesised at generation time). A disfavored Clang
  original would be invisible to it.
- **The ranking probe reads the first parameter type of the resolved `declref`.** It cannot tell a wrapper from its
  original; step 6 covers that only for English code. A Yiddish call that picks the wrong overload *with the same
  first parameter type* is not caught. Task 0110 is exactly that kind of case.
- **The sweep is thin**: about 9 synthesised calls, 6 effective. Step 6 (the `-dump-ast` comparison of English
  code) is the strong test. Keep its sample (`Spikes/bibliotek-calls/samples/English/Sample.swift`) growing with
  every new overload family.
- **W07.8 step 5 hard-codes `-target arm64-apple-macosx27.0`.** This is host-specific (task 0106 F10).

## What the open tasks need from tests

**0106:**
- F5 (CGFloat): a test that the wrapper's type text equals the original's. The interface prints `Swift.Double` for
  Clang fields, so the fixture must be a Clang-style interface written by hand.
- F6: the form check must refuse a call that does not pass the wrapper's own parameters. Add cases to a new
  `W07_8`/`W07_9`-style suite; reuse `forms-bad`-style one-declaration sources.
- F7: Latin letters in a generated name.
- F9: a fixture with `@_semantics("swiftui.requires_constant_range")`.
- H2: see above.

**0107** (the 22 disfavored and label-free-reachable overloads):
- Whatever is decided (an English fallback for the labelled form, or recording the overloads in the manifest per
  D-0065), the test should use `review2/mirror`'s `init<S>(_ title: S, action:)` case, which is absent today.
- **The mutation m3 in the 0108 lockchange README shows the danger:** adding such a wrapper without the attribute
  silently re-routes English `Button("lit") { }` to the String overload. Step 6 catches that; keep it.

**0110** (a sibling overload taken silently):
- My tests cover each wrapper's attribute; none covers the completeness of an overload family.
- A fixture needs a type with two overloads of one base name, differing only in defaulted labels (shaped like
  `overlay(_:alignment:)` and `overlay(_:ignoresSafeAreaEdges:)`), only one of them selected.
- Assert that generation refuses or wraps both. In W07.8, add the reviewer's pair to `Ranking.swift.in`, or better,
  a `-dump-ast` comparison that maps each Yiddish call's wrapper back to the original it forwards to. The ranking
  probe cannot see this case.

## Process notes

- Every locked change I made went: prepared outside the tree, a script that derives it from the locked files plus
  the rule, a `cmp` against a prototype's real output, then an independent review. The prototypes (a patched
  generator with the real library regenerated by `gikh bridge --generate`) found most of the real bugs, among them
  the D-0058 crash, the 62 wrappers, and the mode-6 ArgumentParser.
- Before you claim anything about the library, build such a prototype in a scratch copy of the tree.

HANDOFF: COMPLETE
