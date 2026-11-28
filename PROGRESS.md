# Gikh — progress map

Working branch: **`attempt-003`** (a jj bookmark, off `main` at `18fae58`; this is a colocated jj
repository and work is jj-native, see D-0007). Orchestrator: claude-fable-5-2.
Last updated: 2026-11-28T07:40Z.

What to build: [`gikh-design_5.md`](gikh-design_5.md). How: [`gikh-handover.md`](gikh-handover.md).
Decisions: [`DECISIONS.md`](DECISIONS.md). Tasks: [`tasks/`](tasks/). Evidence: [`evidence/`](evidence/).
Run every check: `scripts/check.sh`.

## Waypoint ladder

| Waypoint | Goal | Status |
|---|---|---|
| **W00** Scaffolding | Infrastructure every later waypoint relies on | **done** — tag `w00-done` (`6fdb74b`), pushed |
| **W01** Toolchain risk spike | Prove every build path and naming assumption | 6 of 8 criteria pass; 2 wait for an unlocked screen ◀ WE ARE HERE |
| **W02** Orthography and lexicon core | Orthography and lexicon rules, implemented and proven | all checks pass and reviewed; tag waits for W01 |
| **W03** Mode B lexer and parsing | Mode B text → parse tree with every name's role known | tests and checks locked; implementation in progress |
| **W04** B→C, build plugin, `gikh compile` | Real Mode B compiles; errors point back at it | not started |
| **W05** `gikh fmt`, bidi annotator, `gikh verify` | One official form; byte-exact round trips | not started |
| **W06** A↔B | Import English Swift; render Yiddish for English readers | not started |
| **W07** ביבליאטעק generator and modules | The framework layer, generated, renames only | not started |
| **W08** Tooling | The rest of the command-line tools | not started |
| **W09a** Example: CLI tool | 100% Yiddish, transpiler-produced, built and running | not started |
| **W09b** Example: SwiftUI app | 100% Yiddish, transpiler-produced, built and running | not started |
| **W09c** Example: Charts app | 100% Yiddish, transpiler-produced, built and running | not started |
| **W09d** Example: SwiftData app | 100% Yiddish, transpiler-produced, built and running | not started |
| **W09e** Example: Gikh code viewer | 100% Yiddish, transpiler-produced, built and running | not started |
| **W10** Code viewer features | Everything the design doc asks of the viewer, with evidence | not started |
| **W11** First fallback-reduction pass | Fewer English names in Mode C | not started |
| **W12** Final audit | Everything verified from scratch; report for the user | not started |

## Last waypoint reached: W00 — Scaffolding

`scripts/check.sh` passes in full: 10 lines, 0 failures (`evidence/W00/check-full-pass.log`).
Tag `w00-done` and branch `attempt-003` are on the remote at `6fdb74b`
(`evidence/W00/ls-remote-after-tag.txt`). Tasks: 7 done, 0 open.

| Check | What it proves | Result |
|---|---|---|
| LOCK | Every file under `Tests/` and `scripts/` matches `Tests/tests.lock` | PASS |
| LOCK-PINNED | The same, judged by the newest waypoint tag's copy of the verifier | PASS |
| W00.1 | `swift build` (with tests), warnings as errors | PASS |
| W00.2 | `check.sh` prints PASS/FAIL per check, fails on any FAIL | PASS |
| W00.3 | Lock verifier rejects edited, unlocked, missing, symlinked files | PASS |
| W00.4 | Task files are valid | PASS |
| W00.5 | This ladder and the decision-log template exist | PASS |
| W00.6 | Branch pushed, `w00-done` tagged | PASS |
| W00.7 | `swift test` runs exactly the expected tests (added by D-0010) | PASS |
| LOCK-AFTER | The lock still holds after every check ran | PASS |

**What happened in W00.** The scaffolding was built in one pass. An independent reviewer then
attacked the test lock and the check runner over six rounds (`evidence/W00/review*.md`),
refusing sign-off twice. Each round's holes were fixed (D-0010, D-0011, D-0012): `scripts/` is
locked like the tests, each check is a standalone script, the runner verifies the lock itself
(before, after, and with the last tag's verifier), and a check that changes the working tree
fails. The lock-change process (decision entry → reviewer sign-off → `Lock-Change:` trailer) was
used for real twice. Risks that remain are listed in D-0011 and D-0012 for you to judge.

## Current waypoint: W01 — Toolchain risk spike

`scripts/check.sh`: 27 lines pass, 2 fail (`evidence/W02/check.log`). The two failures are the
W01 screenshots. **W01 is not reached and not tagged.** It waits for two things from you: an
unlocked screen, and an answer on module names (W01.1 is a stop criterion; see D-0020).

| Check | What it proves | Result |
|---|---|---|
| W01.1 _(stop)_ | Target with Hebrew letters, leading ״, internal ־ builds; another target imports it by name | check passes, but **only through `-module-alias`**; the reviewer does not accept it as met as worded. Needs your answer (D-0014, D-0020) |
| W01.2 _(stop)_ | A Yiddish-named module re-exports Foundation | PASS |
| W01.3 _(stop)_ | Type `״דאטן` and local `דאטן` coexist; declared names with ״ and ־ compile (W01.3b) | PASS |
| W01.4 _(stop)_ | A `.gikh`-only package builds through the plugin; nothing generated outside `.build/` | PASS |
| W01.5 | `gikh compile hello.gikh` produces a working executable | PASS |
| W01.6 _(stop)_ | xcodegen SwiftUI app from one `.gikh` builds, launches, screenshot | **FAIL** — builds with warnings as errors, launches, alive after 10 s; screenshot impossible: screen locked |
| W01.7 _(stop)_ | A deliberate error is reported at `<file>.gikh:N` by `swift build` and `xcodebuild` | PASS (`main.gikh:7`, `error.gikh:16`) |
| W01.8 _(stop)_ | Xcode app with Yiddish product and target names builds and launches | **FAIL** — builds as `״העלא־אפ.app`, launches, alive after 10 s; screenshot impossible: screen locked |

Tasks (W01): 3 done, 1 in review, 1 blocked, 2 open.

**What the spike found** (full reports: `evidence/W01/spike-report.md`, `checks-report.md`):

- Every build path works: SwiftPM plugin, `gikh compile`, and Xcode through the same plugin via
  xcodegen. Generated Swift stays under `.build/`. Errors point at the `.gikh` line in both
  `swift build` and `xcodebuild`.
- Yiddish type, function and variable names with ״ and ־ compile and run, and `״דאטן` (type)
  and `דאטן` (variable) coexist as the design says.
- **Module names are the exception:** SwiftPM turns ״ and ־ into `_` (D-0014).
- Xcode accepts a Yiddish target and product name; only the bundle identifier must be ASCII.
- Plugin builds print a build-system warning about `.gikh` files that warnings-as-errors does
  not catch (task 0018).

## W02 — Orthography and lexicon core: every check passes; not tagged until W01 is

| Check | What it proves | Result |
|---|---|---|
| W02.0 | Lexicon files load; every validation rule rejects what it should | PASS (25 tests) |
| W02.1 | Every allowed pointed letter normalizes to the stored form; idempotent | PASS (13) |
| W02.2 | A name with a format character is rejected, with its position | PASS (7) |
| W02.3 | Final forms at the end of every word, including before a maqaf | PASS (5) |
| W02.4 | English → Yiddish → English identical for the fixture names | PASS (12) |
| W02.5 | Known spelling variants rewritten; unknown words untouched | PASS (6) |
| W02.6 | Colliding Yiddish form or signature in one namespace fails loading | PASS (14) |
| W02.7 | Canonical wins over suggested; the conflict is reported | PASS (14) |
| W02.8 | The lexicon check reports exactly the missing words | PASS (15) |
| W02.9 | The real `lexicon/` loads cleanly | PASS |

How it was done: a designer wrote the format, API skeleton and test plan (D-0017); a second
agent wrote 111 tests from the plan and they were locked; a third implemented against them and
could not touch them. The implementer found one test that contradicted itself (a row count of
33 for a 34-row table) and left it failing; it was fixed through the lock-change process with an
independent sign-off (D-0018). An independent reviewer then agreed on W02.1–W02.8, probed the
implementation with its own inputs and found it honest (`evidence/W02/review.md`). Its other
findings are tasks 0026–0032 (D-0020).

Tasks (W02): 5 done, 2 open (review-and-tag; translation drafting). Follow-ups: 7 open.

## Next: W03 — Mode B lexer and parsing

Design accepted (D-0021): `docs/mode-b-lexer.md`, `docs/w03-test-plan.md`, API skeleton. 81
test functions and 66 fixtures are locked (`evidence/W03/tests-report.md`), with checks
W03.0–W03.7; the implementation is in progress (task 0035).
Same footing as D-0016: W03 cannot be tagged before W01 and W02.

## How far there is to go

W00 took one session, mostly lock hardening; W01's engineering took well under an hour of agent
time. Neither says much about W02–W09, which are far larger. **No estimate yet; confidence:
none.** 16 waypoints remain.

## Running right now

- impl-w03 (opus): implementing W03 against the locked tests; adds swift-syntax (task 0035).

## Recent decisions

- [D-0007](DECISIONS.md) jj-native workflow in the main checkout (the user's instruction)
- [D-0008](DECISIONS.md) Swift Testing for tests
- [D-0009](DECISIONS.md) task validator rules beyond the handover's minimum
- [D-0010](DECISIONS.md) lock and check runner hardened after the first W00 review
- [D-0011](DECISIONS.md) checks become standalone scripts; second-review fixes
- [D-0012](DECISIONS.md) runner guards against checks that tamper; pins the verifier
- [D-0013](DECISIONS.md) W01 agents share the main checkout on disjoint paths
- [D-0014](DECISIONS.md) **Yiddish module names are mangled by SwiftPM — question for you**
- [D-0015](DECISIONS.md) smaller choices made in the W01 spike
- [D-0016](DECISIONS.md) W02 preparation starts while W01 waits for an unlocked screen
- [D-0017](DECISIONS.md) W02 design: lexicon format, orthography rules, GikhCore API
- [D-0018](DECISIONS.md) lock change: a self-contradictory count in a W02.1 test
- [D-0019](DECISIONS.md) choices made while implementing W02
- [D-0020](DECISIONS.md) W02 review follow-ups; **W01.1 is not "met as written"**
- [D-0021](DECISIONS.md) W03 design: Mode B lexer, keyword table, parsing roles
- Earlier: D-0002 `check.sh` layout, D-0003 test lock, D-0004 task template, D-0005 waypoint
  tags, D-0006 W00.1 builds tests. D-0001 (git worktree) is superseded by D-0007.

## Waiting for the user

**1. Please unlock the Mac and keep the display awake.** W01.6 and W01.8 need a window
screenshot, which is impossible with the screen locked. Every later GUI waypoint (W04, W09, W10)
needs the same. After unlocking, `scripts/check.sh` should pass in full.

**2. Module names (D-0014).** SwiftPM cannot produce a module literally named `״יסוד`. Pick one:
alias flags on every consumer; B→C rewrites the import to `_יסוד`; or module names without ״
and ־. **W01 cannot be tagged without your answer** (W01.1 is a stop criterion, D-0020).

**3. Orthography and translation questions from the W02 design** (none blocks the work; each
has a working default, shown in brackets; details in `evidence/W02/design-report.md`):

1. **װ or וו?** The keyword list spells every double vav as two letters (וועקסל, וואַרטן); the
   ligature װ is a single key on the layout. Which is official? [as the list spells them]
2. **Pointing "only where needed":** keep the pointing in פֿונקציע, פֿאַר, אַנדערש, לאָז, טאָן
   and the rest, or drop some? [kept exactly as listed]
3. **ביבליאָטעק or ביבליאטעק?** Approved pointed; written unpointed everywhere else in the
   design doc. Does the library have an English (Mode A) name at all? [pointed; no English name]
4. **Word-final p and f.** Rule 3 says the last letter takes its final form, but a final p-sound
   is written with non-final פּ (קאָפּ), and ףּ is not an allowed letter. [a pointed last letter
   is left as it is; only bare letters get final forms]
5. **Acronyms ending after ״:** final form (רמב״ם) or not (ק״מ)? [final form]
6. **One English word as a Yiddish compound:** must it be one word with no maqaf? [yes]
7. **יסוד = English `Foundation`**, so `import Foundation` ↔ `אימפּאָרט ״יסוד`? [yes; the
   canonical file says `english: foundation`, which an agent inferred: task 0031]
8. **Other invisible characters in names** (U+061C, U+00AD, U+FEFF): forbid them too?
   [yes, planned as task 0026]

**5. Questions from the W03 design** (the first two are real contradictions in the design doc;
no locked test depends on them yet; working defaults in brackets; details in
`docs/mode-b-lexer.md` §13):

1. **Bare regex literals.** With slashes flipped, a Mode B `/` is both the key-path backslash
   and the regex delimiter, and the text cannot tell them apart: `f(/.א, /.ב)` is two key paths
   or one regex. [Mode B regexes are written only as `#/…/#`; importing English code with a bare
   regex reports it]
2. **A literal `/(` inside string text** reads as the flipped interpolation. [it must be written
   with an escape; string text is never changed]
3. **Which spellings count as "all Swift keywords"?** [a list of 114; `_`, the `#file` family
   and attribute names such as `@escaping` go through the macro dictionary instead]
4. **Compound keywords built from words** (`willSet` = will + set, `Self` = ״ + self), or their
   own single words? [built from words]
5. **A name whose Yiddish word is also a reserved keyword's word** must be written in backticks
   in Mode B. Accept, or forbid such sharing? [accept]
6. **Suggested words in the keyword table**: the design doc says the table is generated from
   the canonical lexicon. [canonical first, suggested where there is no canonical word]

**4. Keyword suggestions are ready for your review** (no action needed for the build): 66 Swift
keywords drafted in `lexicon/suggested.yaml`, with alternatives, origin and reasoning for each in
`lexicon/candidates.yaml`; a table to skim is in `evidence/translations/keywords-report.md`. The
translator is least sure of any→אַבי, super→סופּער, unowned→הפֿקר, default→געוויינטלעך,
init→שאַפֿן, and notes that canonical guard→היטער is a noun where the other statement keywords
are infinitives. Nothing is approved until you move it to canonical.

For information:

- Local `main` is one commit (`18fae58`, the v5 design docs) ahead of `origin/main`. Pushing
  `attempt-003` publishes that commit on the `attempt-003` branch only; `main` is not pushed.
- Your uncommitted `.explainer/index.html` is in its own jj change `xsylytow` on top of `main`.
- **Open question (D-0007):** how parallel coding subagents should be isolated in this jj
  repository (jj workspaces are the likely answer). Until it is settled, coding subagents run one
  at a time in the main checkout.
- **Accepted risks in the lock (D-0011, D-0012)** are listed there for your review.
