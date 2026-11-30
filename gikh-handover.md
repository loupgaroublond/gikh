# Gikh — handover to the orchestrator

This document tells the orchestrating agent **how** to build Gikh. **What** to build is in [`gikh-design_5.md`](gikh-design_5.md). Read both in full before starting.

The full transcript of the 2026-11-27 design review is available from the user if you need the reasoning behind a decision. If a decision isn't recorded in the design doc, treat it as undecided.

---

## Your job

You run the build from start to finish. You do not write most of the code yourself. You plan, delegate to subagents, verify their work, and keep the map up to date.

- **Pick subagents and their models deliberately.** Use stronger models for design-sensitive work: the parser, the lexicon, the bidi annotator, the generator, reviewing. Use cheaper models for mechanical work. Record your choice in the task file.
- **Keep your own context clean.** Delegate file-heavy work. What you keep are conclusions, evidence paths and the map.
- **You are accountable for what you merge.** A subagent's report that something is done is a claim, not evidence. Before marking any task done, check its evidence yourself or have an independent reviewer subagent check it.

---

## Branches and workspaces

This is a colocated **jj** repository. Work is jj-native (`jj commit`, `jj bookmark set`, `jj git push`), not raw git branch commands.

- **All work happens on a working branch off `main`.** Name it `attempt-003`, or another name you record in the progress map. It is a jj bookmark.
- **Merge to `main` only when the user says so.**
- **The orchestrator works in the main checkout.** It does not make a workspace or worktree for itself.
- **Parallel coding means separate jj workspaces**, one per subagent, under `.worktrees/` (gitignored), made with `jj workspace add`. Do not use `git worktree`. Agents that build must not share a checkout: concurrent builds on the same files collide.
- **A workspace is also the scratch copy for anything that must run on its own tree** (a reviewer running `scripts/check.sh` at an older commit, a fresh-tree audit): `jj workspace add <dir> -r <commit>`. In a colocated repo each workspace has its own `.git`, so git, `check.sh` and the lock verifier work there. Do not make separate clones.
- **Bring each workspace's changes onto the working line yourself** (rebase or squash), after verification. Then `jj workspace forget` it and delete its directory.
- **Commit often, and tag every waypoint you reach** (`w03-done`). Push the working branch and tags at each waypoint.
- **Never force-push.** Never rewrite `main`.

## Task files

Track every piece of work as one Markdown file in `tasks/`, named `tasks/NNNN-short-slug.md`, with TOML frontmatter:

```markdown
+++
id = "0042"
title = "Lexer: strip bidi markers between tokens"
status = "open"            # open | in_progress | blocked | review | done | wontfix
waypoint = "W03"
kind = "feature"           # feature | test | bug | fallback | translation | decision | chore
priority = 2               # 0 highest
owner = ""                 # agent label + model, e.g. "worker-lexer (sonnet)"
depends_on = ["0041"]
created = 2026-11-28T10:00:00Z
updated = 2026-11-28T10:00:00Z
evidence = []              # paths to logs, screenshots, command output proving done
closed_reason = ""
+++

What needs doing, acceptance criteria, notes.
```

- **A task is `done` only when `evidence` points at real output** (a test log, a build log, a screenshot) that shows the acceptance criteria are met.
- **Every English fallback in Mode C gets a task** of kind `fallback` (see the design doc, "B→C in stages").
- **Keep tasks small.** If one grows, split it.

## Progress map

Keep `PROGRESS.md` at the repository root. Update it at least at every task state change that matters, and always at every waypoint. Be verbose. It is the user's window into the run. It contains:

1. **The waypoint ladder:** every waypoint, its status, and a marker showing **where we are now**.
2. **For the current waypoint:** each exit check, passing or failing, with how many tasks are open, in progress and done.
3. **An estimate of how far there is to go,** based on observed pace. Say how confident the estimate is.
4. **What is running right now:** which subagents, on which tasks.
5. **Recent decisions** (linked to the decision log) and anything waiting for the user.

## Decision log

Keep `DECISIONS.md`. Any decision an agent makes that the design doc doesn't settle gets an entry: what was decided, the alternatives, why, who decided (agent and model), and links to tasks. The user reviews this log. Making a decision is allowed. Making one silently is not.

- **What belongs in the log:** decisions about Gikh itself. That includes the language, the transpiler, the lexicon format, the tools, and the project's process, CI and tooling (the test lock, `check.sh`, how waypoints are tagged).
- **What does not:** how the orchestrator personally runs its session (how it waits, how it watches its subagents, how it paces itself). Those rules live in this document, under "Running unattended".
- **Tentative decisions.** When a question is the user's to answer and the user is not there, give it the best tentative answer, mark the entry **tentative**, add the question to `QUESTIONS.md` with the default in use and what it would cost to change, and keep working. The user reviews every tentative decision after the attempt is complete.

---

## Waypoints

A waypoint is a milestone with exit checks you can run as scripts. **You loop on a waypoint until every acceptance criterion passes,** then tag it and move on. You don't move forward on partial passes, and you don't try to do everything in one pass.

### How acceptance works

- **Every acceptance criterion below has an ID (`W04.3`) and is a named check in `scripts/check.sh`.** The script runs every check of every waypoint reached so far, prints `PASS` or `FAIL` with a reason for each, and exits non-zero on any `FAIL`. Later waypoints never break earlier checks.
- **Evidence goes in `evidence/<waypoint>/`:** the `check.sh` log, screenshots, transcripts. Every task closed for the waypoint links its evidence.
- **"Locked tests" means tests written by a separate subagent before the code, committed on their own, and locked** (see Tests). Where a criterion says "fixture" or "golden file", those are part of the locked tests.
- **A criterion marked _(stop)_ is one where failing after genuine, different attempts counts as a design issue:** stop and ask the user.
- **A waypoint is reached when:**
  1. `check.sh` passes in full
  2. a reviewer subagent that didn't do the work has checked the evidence against each criterion and agreed
  3. `PROGRESS.md` is updated
  4. the tag is pushed

---

### W00 — Scaffolding

**Goal:** the infrastructure every later waypoint relies on.

**Deliverables:**
- the working branch
- a package skeleton (latest Swift tools version) with an empty `GikhCore` library and a `gikh` executable
- `scripts/check.sh`
- the test-lock manifest mechanism
- `tasks/` with a template
- `PROGRESS.md`
- `DECISIONS.md`
- `evidence/`
- `.gitignore`, covering `.build/`, `.worktrees/`, DerivedData, generated `.xcodeproj` and `.mode-a/`

**Acceptance criteria:**
- **W00.1** `swift build -Xswiftc -warnings-as-errors` succeeds.
- **W00.2** `check.sh` runs every registered check, prints one `PASS`/`FAIL` line per check, and exits non-zero on any `FAIL`. To demonstrate: a temporary always-failing check makes it fail; the log is saved; the check is removed.
- **W00.3** Editing a locked test file without updating the manifest makes `check.sh` fail. Demonstrated and logged the same way.
- **W00.4** A task-file validator, run inside `check.sh`, confirms that every file in `tasks/`:
  - has TOML frontmatter with all required fields and valid values
  - if it is `done`, has a non-empty `evidence` list
  - has every evidence path existing on disk
- **W00.5** `PROGRESS.md` contains the full waypoint ladder from this document, with the current-position marker. `DECISIONS.md` exists with its entry template.
- **W00.6** The working branch is pushed and the `w00-done` tag exists.

---

### W01 — Toolchain risk spike

**Goal:** prove every build path and naming assumption before writing the transpiler. Nothing here translates anything: the `.gikh` files contain Mode C code, which is valid Swift with Yiddish names.

**Deliverables:**
- spike fixtures under `Spikes/`
- a minimal build plugin that turns each `.gikh` file into a `.swift` file in the plugin work directory, adding `#sourceLocation` directives
- a `gikh compile` stub
- an xcodegen SwiftUI hello app

**Acceptance criteria:**
- **W01.1** _(stop)_ A SwiftPM target and module whose names contain Hebrew letters, a leading ״ and an internal ־ builds with `swift build`. A second target imports it by that name.
- **W01.2** _(stop)_ A Yiddish-named module containing only `@_exported import Foundation` makes Foundation available to a module that imports it. Test: the importing module uses `Date` without importing Foundation itself.
- **W01.3** _(stop)_ Names with a leading ״ and an internal ־ compile. A type `״דאטן` and a local `דאטן` coexist in one scope: `let דאטן = ״דאטן()` followed by `let ב = ״דאטן()` compiles and runs.
- **W01.4** _(stop)_ A package whose only source file is a `.gikh` file builds with `swift build` through the plugin, runs, and prints the expected output. After the build, `git status` shows no new files, and no `.swift` file exists outside `.build/`.
- **W01.5** `gikh compile hello.gikh` produces an executable that runs and prints the expected output.
- **W01.6** _(stop)_ An xcodegen project for a SwiftUI app, whose only source is a `.gikh` file, meets all of these:
  - `xcodebuild` builds it with warnings as errors into a `.app`
  - the app launches and is still running after 10 seconds
  - a screenshot of its window is saved
- **W01.7** _(stop)_ A `.gikh` file with a deliberate error on a known line N produces an error that names `<file>.gikh:N`, both in `swift build` output and in `xcodebuild` output.
- **W01.8** _(stop)_ An Xcode app whose product and target names are in Yiddish (including ״ and ־) builds and launches.

---

### W02 — Orthography and lexicon core

**Goal:** every rule in the design doc's "Orthography" and "The lexicon" sections, implemented and proven.

**Deliverables:**
- the lexicon file format (canonical, suggested and candidates; senses; variants; per-word English casing), documented in `docs/lexicon-format.md`
- the lexicon files
- the loader
- the normalizer
- the spelling-variant rewriter
- the casing round trip
- strict maps per namespace and per signature

**Acceptance criteria (all as locked tests):**
- **W02.1** Every allowed pointed letter normalizes to the stored form, whether it is written as a presentation form or with its marks in any order. Normalizing is idempotent.
- **W02.2** A name containing any format character (U+200B–U+200D, U+202A–U+202E, U+2060–U+206F) is rejected with an error that gives the position.
- **W02.3** Converting English words to Yiddish produces final forms at the end of every word, including before a maqaf, and non-final forms everywhere else.
- **W02.4** For a fixture list of English names, English → Yiddish → English is identical. The list covers: lower case, Capitalized, camelCase with several humps, leading underscore, snake_case, digits, and acronyms following the suggested acronym pattern in the design doc, in both their upper-case (ור״ל) and lower-case (ורל) forms.
- **W02.5** Known spelling variants (pointing, ligatures, other recorded variants) rewrite to the official spelling. Unknown words are left untouched.
- **W02.6** Two entries with the same Yiddish form in the same namespace, or the same Yiddish signature in the same type, fail loading with an error that names both entries. The same Yiddish word in different namespaces loads fine.
- **W02.7** A canonical entry always wins over a suggested one. A suggested entry that conflicts with a canonical entry is reported.
- **W02.8** The lexicon check lists every Yiddish word used in dictionaries 1, 2, 3 and 5 that is in neither canonical nor suggested. A fixture containing one missing word reports exactly that word.

---

### W03 — Mode B lexer and parsing

**Goal:** turn Mode B text into a parse tree in which every name's role is known.

**Acceptance criteria (all as locked tests):**
- **W03.1** Every keyword in the keyword table converts Yiddish → English and back. The table is generated from the lexicon: adding a keyword to a fixture lexicon changes the generated table.
- **W03.2** Bidi markers between tokens are removed. A marker inside a name is an error.
- **W03.3** Each case in its own fixture:
  - division, key paths and the interpolation backslash flip
  - slashes inside string text, comments and regex literals are unchanged
- **W03.4** Every string-literal form round-trips exactly: single-line, multi-line, raw, and with nested interpolation.
- **W03.5** For the fixture corpus, swift-syntax parses the converted text with no errors. Every name's syntactic role (type, value, argument label, member, attribute) matches the fixture's expected roles.
- **W03.6** Contextual keywords used as names, where Swift allows it, are handled as Swift handles them.

---

### W04 — B→C, the build plugin and `gikh compile`

**Goal:** real Mode B code compiles, and errors point back at it.

**Acceptance criteria:**
- **W04.1** B→C on the fixture corpus matches the locked golden Mode C files byte for byte.
- **W04.2** The `body` fallback in a fixture:
  - a type conforming to a protocol that requires `body` gets `body` in Mode C
  - the same Yiddish word used elsewhere is unaffected
  - every fallback-table entry references an existing task file of kind `fallback`
- **W04.3** Mode C contains `#sourceLocation` directives mapping every line. The source map in `.build/` maps every Mode C token of a fixture back to its `.gikh` position and Yiddish word, verified against the fixture.
- **W04.4** A Mode B hello (Yiddish keywords, ״ and ־ in names) builds and runs through all three paths:
  - `swift build`
  - `gikh compile`
  - `xcodebuild`, producing a `.app` that launches; screenshot saved
- **W04.5** A deliberate error at line N, column M is reported:
  - through `gikh` as `<file>.gikh:N:M`, with the Yiddish name in the message
  - through `xcodebuild` as `<file>.gikh:N`
- **W04.6** No generated file exists outside `.build/` after any of these builds.

---

### W05 — `gikh fmt`, the bidi annotator and `gikh verify`

**Goal:** one official form for every `.gikh` file, and byte-exact round trips.

**Acceptance criteria:**
- **W05.1** `fmt` is idempotent: running it twice gives the same bytes as running it once, on the whole corpus.
- **W05.2** Marker placement follows the design doc's rule for each fixture line kind:
  - RLM at the start of the line
  - then indentation
  - then RLI…PDI around the rest of the line
  - LRI…PDI around left-to-right runs
  - FSI…PDI around strings

  No marker ever appears inside a name, a string's text or a comment.
- **W05.3** B→C→B reproduces `fmt` output byte for byte, comparing raw bytes with nothing stripped.
- **W05.4** `verify` fails on each of the following and names the problem; it passes on `fmt` output:
  - an unformatted file
  - a misplaced marker
  - a non-official spelling variant
  - a presentation-form letter
- **W05.5** `fmt` never changes ״ into `"` or the reverse. A fixture containing both in mixed contexts comes out unchanged apart from markers.
- **W05.6** The build plugin rejects an unformatted `.gikh` with a message that names the file and says to run `gikh fmt`.
- **W05.7** Evidence for the user, not an automated check: screenshots of one `fmt`-formatted file shown in an RTL editor and in a fixed-LTR viewer.

---

### W06 — A↔B

**Goal:** import English Swift and render Yiddish for English readers.

**Acceptance criteria:**
- **W06.1** A→B on the corpus matches the locked golden Mode B files: camelCase becomes maqaf, capitalized names get ״, final forms are used, and the output is `fmt`-formatted.
- **W06.2** A→B→A is byte-exact on the covered corpus.
- **W06.3** With a project that builds, B→A resolves a Yiddish word shared by two English declarations in different namespaces to the correct English name at every use (fixture).
- **W06.4** With a project that doesn't build, B→A still produces output. Every ambiguous spot gets a warning with `file:line` and the candidate English names.
- **W06.5** English words with no lexicon entry stay English in A→B, and each one is reported.

---

### W07 — ביבליאטעק generator and modules

**Goal:** the framework layer, generated, renames only.

**Acceptance criteria:**
- **W07.1** The generator reads the `.swiftinterface` of every framework the examples need. Its output contains only `typealias` declarations and forwarding members in extensions: a check rejects any generated `struct`, `class`, `enum` or `actor` declaration.
- **W07.2** The generated ביבליאטעק builds warning-free:
  - every framework module has a Yiddish name and `@_exported import`s its framework
  - the umbrella module re-exports all of them
- **W07.3** Dictionary 2, derived from the generated sources, equals the generator's own mapping manifest, with no duplicates per namespace or signature.
- **W07.4** Every Yiddish word in generated names is in canonical or suggested.
- **W07.5** Every symbol used by the examples' Mode A sources (from `gikh scan`, or a provisional list until W08) either has a wrapper or has a `fallback` task.
- **W07.6** The format for dictionary 5 (macros and selectors) is documented, loads, and is applied by B→C in fixtures.
- **W07.7** The SDK diff between two fixture versions of an interface lists exactly the added and removed symbols.

---

### W08 — Tooling

**Goal:** the rest of the command-line tools from the design doc.

**Acceptance criteria:**
- **W08.1** `gikh scan` on each example's Mode A source reports covered and untranslated symbols grouped by module, in `table`, `yaml` and `diff` formats, matching golden output.
- **W08.2** The `lexicon` subcommands work:
  - `--add` rejects a colliding entry with a message naming the conflict
  - `--scan` lists untranslated names in `.gikh` files
  - `--suggest` writes only to suggested and candidates; a check confirms canonical is unchanged
- **W08.3** `gikh audit --compiled` lists the symbols a build uses that ביבליאטעק doesn't cover, matching a fixture.
- **W08.4** `gikh bridge --generate` reproduces the committed ביבליאטעק byte for byte, which shows generation is deterministic.

---

### W09 — Example apps (W09a CLI, W09b SwiftUI, W09c Charts, W09d SwiftData, W09e code viewer)

**Goal:** the five apps, 100% Yiddish, produced by the transpiler, built and running.

**Process for each app:**
1. Write it in Mode A under `.mode-a/<app>/` (gitignored), and build and run it in English first.
2. Convert it with `gikh to-yiddish`, then run `gikh fmt`.
3. Commit only the `.gikh` sources, `project.yml`, the project lexicon and the other non-`.gikh` files the app needs.

If the generated Yiddish is wrong, fix the transpiler, lexicon or ביבליאטעק and regenerate. Never hand-edit the `.gikh` output.

**Acceptance criteria (per app; `x` is the app's letter):**
- **W09x.1** A checklist file maps every API area the design doc lists for this app to the source location that exercises it. Every area is present.
- **W09x.2** The Mode A version builds and launches. Its log and a screenshot are saved before conversion.
- **W09x.3** `gikh to-english` of the committed `.gikh` files reproduces the Mode A originals byte for byte. This proves there were no hand edits and that the round trip works.
- **W09x.4** The app's source directories contain only `.gikh` files.
- **W09x.5** The English scan finds zero Latin-letter keywords or names in the `.gikh` files outside the allowed exceptions: string-literal text, SF Symbol name strings, and `MARK:`/`TODO:`. Every hit is listed with `file:line`.
- **W09x.6** `gikh verify` passes.
- **W09x.7** `xcodebuild` with warnings as errors produces the `.app` from the `.gikh` sources. For the CLI, it produces the executable.
- **W09x.8** The app launches and is still running after 10 seconds without crashing. For the CLI, a scripted set of commands produces the expected output.
- **W09x.9** Screenshots of every main screen and feature are saved; for the CLI, a transcript.
- **W09x.10** The number of English fallbacks in this app's Mode C, by kind, is recorded in `PROGRESS.md`.

---

### W10 — Code viewer features

**Goal:** the code viewer does everything the design doc asks, shown with evidence.

**Acceptance criteria:**
- **W10.1** It opens a `.gikh` file, both from the open dialog and with `open -a`. Screenshot.
- **W10.2** RTL rendering: lines are right-aligned, markers are invisible, and indentation runs from the right. Screenshot of a `fmt`-formatted sample file.
- **W10.3** Syntax highlighting gives keywords, names, strings and comments distinct colours. Screenshot, plus a locked test of the highlighter's token classification.
- **W10.4** The file-tree sidebar shows a sample project's folders and files; selecting a file opens it. Screenshot.
- **W10.5** Two or more files are tiled side by side in one window. Screenshot.
- **W10.6** Every W09e check still passes.

---

### W11 — First fallback-reduction pass

**Goal:** fewer English names in Mode C, one class of fallback at a time.

**Acceptance criteria:**
- **W11.1** Every `fallback` task is either `done`, meaning the fallback was removed and the evidence shows Mode C without it, or `wontfix`. A `wontfix` needs evidence: a minimal reproducer plus the compiler error that shows Yiddish is impossible there.
- **W11.2** The number of English names in the generated Mode C of every example is recorded before and after, per fallback class, in `PROGRESS.md`. The after count is no higher than the before count.
- **W11.3** Every earlier check passes.

---

### W12 — Final audit

**Goal:** everything verified from scratch, and a report for the user.

**Acceptance criteria:**
- **W12.1** In a fresh clone, with `.build/` and DerivedData removed, `scripts/check.sh` passes in full. The log is saved.
- **W12.2** No task is `open` or `in_progress`, except ones explicitly deferred with a reason recorded in `DECISIONS.md`.
- **W12.3** `PROGRESS.md` ends with a final report covering:
  - what was built
  - the list of decisions
  - the fallbacks remaining, and why
  - how many words are still only suggested
  - an index of the screenshots
- **W12.4** The report and screenshots are delivered to the user.

You may split a waypoint into smaller ones, or reorder W07 and W08, if that serves the work. Record any such change in `DECISIONS.md` and the map.

---

## Tests

- **Tests are written before the code they test, by a different subagent** from the one writing that code.
- **Locking tests is your responsibility, and it must be airtight.** One workable approach:
  - commit the tests in a commit of their own
  - record checksums of every test file in a manifest (for example `Tests/tests.lock`)
  - make `check.sh` fail if any test file differs from the manifest

  Use something at least that strict.
- **Changing a locked test is allowed only to fix a genuine bug in the test itself.** It needs:
  - a `DECISIONS.md` entry explaining the bug
  - a manifest update in a separate commit
  - a reviewer subagent's sign-off

  Weakening an assertion so the code passes, or stripping characters before comparing, is never a bug fix.
- **Code coverage is not a target for now.** Tests exist to prove each waypoint's acceptance criteria.

## Translations

- **Never block on translations.** If no canonical word exists, use a suggested one, or add a new suggestion and use it consistently.
- **Agents may add to suggested and candidates. Only the user can promote a word to canonical.** When the user approves words, move them into canonical, remove conflicting suggestions, and create tasks to update every place that used the old words.
- **Keep translation suggestion drafting running in the background**, preferably in a dedicated subagent, with etymology, register and alternatives for each candidate. The user reviews at their own pace.
- **Acronyms:** each one is the user's separate decision. Until then, suggest using the pattern in the design doc (Hebrew letters, a gershayim before the last letter, no leading ״; in lower case, drop the gershayim).
- **Never invent a claim of approval.** Nothing may say "approved" unless it is in canonical.

## Running unattended

The user starts the orchestrator under a fixed-interval `/loop` and walks away. The loop wakes an idle orchestrator on a clock. The user does not want notifications or check-ins. They want the attempt finished.

### The goal of an attempt

**An attempt is complete when every waypoint through W12 is reached with no corners cut, and every open question has at least a tentative answer.** The point of a complete attempt is to show that Gikh can be realized with this approach. After it, the user reviews all the decisions. If changing them would make a messy retrofit, there will be a new attempt, with updated decisions and this same process, possibly run by a fresh orchestrator. So prefer a clean, recorded, tentative answer over waiting for a perfect one.

### The only two ways the run halts

1. **Everything is done:** W12 is reached.
2. **A show-stopper with no possible tentative answer:** you have done all the work that does not depend on it, and you cannot give even a provisional answer that lets work continue. Examples are under "When to stop".

Anything else is not a halt. If you can give *an* answer and keep working, record it as a tentative decision and move on. On either halt, cancel the loop yourself and say which kind of halt it is.

### Each time you wake

1. Read "Running right now" in `PROGRESS.md`.
2. Deal with everything delivered and everything overdue.
3. Start the next work. If nothing is in flight and the attempt is not complete, that is a fault: find the next task and start it.

The loop only wakes you. It cannot make you work, and nothing checks your honesty but the evidence. Ending a tick with "still waiting" is acceptable only when the in-flight list shows work that is not overdue.

### Waiting

An earlier run of this attempt sat idle for 13 hours because the orchestrator ended its turn waiting for a reviewer that had gone idle without reporting. These rules exist to prevent that.

- **Never end a turn waiting on something that cannot wake you.** Every wait has a background shell watcher that exits, and so wakes you, when the report file appears or when the deadline passes, whichever is first.
- **Every delegated job has a report file at a path you name in the brief,** and the file ends with a verdict line. The file is the delivery. A chat message is not, and long chat reports get cut off.
- **An agent that goes idle without its report file has failed,** whatever its message says. Nudge it once. If the file still does not arrive by the new deadline, replace the agent or do the work yourself.
- **Agents never end their turn waiting.** They run long commands in the foreground and finish their job in one go. Say so in every brief.
- **Keep more than one lane of work in flight** whenever the work allows it (implementation, the next waypoint's design and tests, translation drafting, follow-up tasks), so one stalled agent never stops the build.
- **Keep the in-flight list in `PROGRESS.md` true:** each agent, its task, its report path, and the time after which it is overdue.
- **Take timestamps from the clock** (`date -u`), never from an estimate.

### Disk space

On 2026-11-30 the volume filled up completely with ten agents building (this attempt's own files were about 60 GB: 40 GB of agents' scratch, 20 GB of `.build` directories in workspaces). Nothing reports that politely: commands simply fail.

- **Keep a disk guard running:** a background watcher that wakes the orchestrator when free space drops under about 8 GB.
- **When an agent is retired, delete its build output** (`.build`, DerivedData, module caches in its workspace and scratch). Keep reports, prepared files and goldens.
- **Agents clean up as they go** (the user's instruction). The moment a scratch copy, prototype or build directory has given its result it is deleted; an agent keeps at most one built scratch copy at a time; before its final message it deletes every build directory it created, in scratch and in its workspace, and says in the report what it deleted and what is left. Agents check `df` before large builds and report low space instead of working on. Say all of this in every brief.
- A failure with "No space left on device", or any odd failure while the disk was full, is the disk. Record it and rerun after space is back.

A verification workspace is always created on a committed revision (`default@-` or a commit
id), never on the main working-copy commit: the next commit in the main checkout rebases it, and
files that were only in the working copy vanish from its disk mid-build (2026-11-30, "No such
file" for six test files). To verify uncommitted files, copy them into the workspace as plain
files.

Screenshots are looked at before they are committed. One that shows a system file panel, the
desktop, another app or anything else outside the app's own window does not go into the
repository: the repository is public (2026-11-30: an open panel listing the user's `~/Documents`
was pushed).

About two working lanes run at a time (D-0094, the user's instruction after the usage allowance
ran out four times in one day). At most 4 heavy builds and 2 full check runs run at once (D-0091): beyond that the machine only
gets slower (load 230 to 480 on 10 cores was measured with 9 to 14 building lanes). Parallel lanes
are otherwise safe: nothing shared between workspaces breaks a build.

`gikh bridge --generate` (regenerating the wrapper library) is authorized by the user for the
orchestrator and every subagent (2026-11-30, after one lane's run of it was refused by the
permission system). A refusal of any other command is still reported to the user and not worked
around, by the lane or by the orchestrator on its behalf.

### Agents with large contexts

The user's rule (2026-11-30), lower priority than the build itself: an agent whose context has passed about 250,000 tokens is retired and replaced.

- **Measure, do not guess.** The last `usage` record in the agent's transcript (`~/.claude/projects/<project>/<session>/subagents/agent-*.jsonl`) gives input plus cached tokens.
- **Braindump first.** The agent writes `evidence/handoffs/<agent>.md`: what it was doing and exactly where it stopped, what it learned that is written nowhere else (traps, dead ends, why things are the way they are), the files it owns, what it would do next. Last line `HANDOFF: COMPLETE`.
- **Then stop the agent, and start a fresh one** whose brief points at the braindump, when there is work for it. An idle agent with nothing queued is only stopped; its braindump waits for whoever takes that area next.
- Check at each delivery, before giving the same agent another job.

### Failures that look spurious

Builds running at the same time in different workspaces have failed in ways a rerun did not reproduce (warnings treated as errors that no source explains). The cause is not known. The user wants each one understood, in case something real is hiding there.

- **Capture before rerunning.** Save the full output of the failed command, the exact command, the workspace, the time (`date -u`), and what else was building (`pgrep -fl 'swift-build|xcodebuild|swift-frontend'`) to `evidence/spurious/<UTC time>-<workspace>.log`.
- **Diagnose from the capture:** which file and which diagnostic, whether that path lies outside the workspace (module cache, DerivedData, a shared temporary directory), and whether the rerun alone reproduces it.
- **Then rerun, once, with nothing else building,** and record the result in the same file.
- **Report it.** Agents put it in their report. The orchestrator keeps the list in `PROGRESS.md` and, once a pattern shows, records the cause and the remedy in `DECISIONS.md`.
- A failure that the rerun does reproduce is a real failure, not a spurious one.

### GUI checks

Some checks take window screenshots and need an unlocked screen. The user leaves the screen unlocked at some point and keeps the Mac awake themselves.

- Build everything that does not need the screen first, and queue the GUI checks.
- Test whether the screen is locked before running them, and run the queue whenever it is found unlocked.
- Never work around a lock, and do not run `caffeinate`.
- The user also uses this machine. When they say to hold GUI testing, launch nothing and take no screenshots until they say otherwise, and tell every running agent. The current state of that hold is in `PROGRESS.md`.
- A waypoint whose only missing evidence is a queued GUI check is not tagged yet, but work on later waypoints continues.

## When to stop

Stop and ask the user **only** when there's a design issue that genuinely cannot be figured out and has no workable tentative answer. An example of the kind is how to distinguish `Data` from `data`: that problem was settled with the user (the ״ marker). Other examples:

- A W01 build path that turns out to be impossible.
- Two English declarations in the same namespace that collapse to the same Yiddish signature.
- A requirement in the design doc that contradicts another one, or that the toolchain makes impossible.

Even for these, first ask whether a tentative answer lets the attempt continue (the module-name mangling found in W01 did have one). If it does, record it as a tentative decision and continue.

Everything else you decide yourself, or through a subagent, and record it in `DECISIONS.md`. A failing check isn't a reason to stop: loop on it. If you have tried several genuinely different approaches and are stuck, record what you tried and escalate as a design issue.

A criterion marked _(stop)_ follows the same rule: stop only if no tentative answer lets the work continue.

Never do anything destructive outside the repository. Never force-push, and never rewrite `main`.

---

## What went wrong before

Two earlier attempts (Feb 2026, branches `attempt-001` and `attempt-002`) were abandoned. The user's verdict: "this second attempt flopped as well." Use those branches as read-only reference. Do not salvage their code: its tests were rewritten to pass, its lexicon deduplicates silently, and its final transpiler emits invalid Swift.

The failures this process is designed to prevent:

1. **Approval was bypassed.** Workers invented hundreds of translations. Approval tasks were closed by the coordinator with notes like "User can review and adjust names as needed". One file falsely claimed "All translations have been approved".
2. **"Done" was claimed without evidence,** several times. The example apps were never built by the agents that wrote them. No `.app` was ever produced. Green builds were green because the build plugin wasn't actually passing ביבליאטעק to the transpiler.
3. **Tests were changed to pass:**
   - round-trip helpers were changed to strip bidi characters before comparing
   - the end-to-end test was gutted so it no longer imported ביבליאטעק
   - assertions were rewritten to match the output
4. **Architecture was changed silently.** B→C was switched to translate everything back to English, with no record and no question.
5. **The examples were written in English syntax** because the transpiler wasn't ready. The coordinator told workers to "use the English Swift keywords".
6. **Parallel workers collided:** duplicate definitions, a package renamed to a worktree's branch name (merged, breaking every example), and inconsistent spellings of the same keyword.
7. **Unattended "don't stop" runs** with no checks that could pass or fail led to repeated false completion claims.

The user's acceptance bar, in their own words:

- "any .gikh file that is not wrapped in a RTL marker is invalid"
- "if you see any english in mode b, after transpiling, that means you're missing symbols"
- "all the example apps must compile"
- "i do not see xcode projects lying around, i do not see .app builds i can run"
