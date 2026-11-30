# Review 16: D-0063, a lock change to checks W07.5 and W07.2

**Reviewer:** claude-opus-5-5, independent of the scripts' author.

**Method.**
- Read-only, apart from this file. I made no jj or git writes.
- I ran no build. Every run used the scripts' own Python, extracted unchanged from the proposed copies, on scratch copies under `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/d0063-review/`:
  - `root/` holds `bibliotek/`, `tasks/` and the script;
  - `modea/` is a copy of `.mode-a` without builds;
  - `pkg/` is a copy of the root package, used for `swift package dump-package` and `describe`.
- W07.2's module check read the main checkout's existing `.build/debug`, read-only.

## 1. My own diffs

**`W07.5.sh`.** Only the step-2 block changes. That is the block between `W08-REPLACE-BEGIN` and `W08-REPLACE-END`:
- one new `SDK=` line;
- the SDK passed to the heredoc;
- the token rule rewritten (lines 315–503 of the new file);
- the `else` branch changed from a NOTICE to `NOT RUN`, which fails under `GIKH_SAVE_EVIDENCE`.

Steps 1 and 3 are byte-identical. The YAML helpers inside the heredoc are also unchanged.

**`W07.2.sh`.** Only these lines are added:
- `swift package dump-package` into `dump.json`, passed as `argv[6]`;
- `interface_language_mode` and `package_language_mode`;
- a three-way equality check per wrapper target;
- one summary line.

Nothing else changes. No pre-existing line was altered, apart from the extra argument on the `python3` line.

## 2. `W07.5.sh`: the rule for SYMBOLS.md

**Does the rule match G4?** Yes:
- A backticked token is counted only when it starts with an upper-case letter.
- It must also be declared by a configured interface (as a type, protocol, type alias or associated type, at any nesting).
- And it must not be declared by the app itself (as a type, or as a generic parameter).
- A counted token must then be the `english` of a selection symbol.

**What the script adds to G4** (D-0063 must record these additions):
- **Namespace fit.** The selection namespace must fit the declaration's parent path (`fits`). This is stricter than G4, which only asks for "a selection english".
- **Placeholders.**
  - Single letters, optionally followed by one digit (`T`, `V2`), are skipped.
  - Module and group names are skipped.
  - Generic placeholders are skipped only when they are generic parameters of the base type of the same span (`KeyPath<Root, Value>`). This is narrow and sound; in my injection run, `KeyPath<Root, Value>`, `Binding<Value>` and `T?` all passed.
- **Unknown tokens.** A token that neither an interface nor the app declares is printed as a FINDING. It fails unless it is in `NICKNAMES`.
- **"Any new unknown name fails"** means exactly this: an upper-case backticked token that no configured interface and no app source declares, and that is not one of the three hard-coded nicknames.

**Reruns.**

| Run | Result |
|---|---|
| Real `.mode-a` | rc 0: `226 framework type names are selected (9 … own …, 3 … nicknames)`, plus 3 FINDINGs (`AxisPosition`, `ChartScrollableAxes`, `StackingMethod`) |
| Selection without `FileDocument.ReadConfiguration` | rc 1: `not selected: ReadConfiguration` |
| Selection without `NSViewRepresentable.Context` | rc 1: `not selected: Context` |
| Selection without `NavigationSplitView` (my choice) | rc 1 |
| Injected app types `FileNode`, `Pane` | rc 0 |
| Injected unknown name `FooBarWidget` | rc 1: `… NEW …` |
| Injected unselected real type `NSSplitViewController` | rc 1 |
| Injected `NSViewControllerRepresentable.Context` | rc 1: on the outer type, not on the nested one |
| Originals absent, `GIKH_SAVE_EVIDENCE=1` (whole script) | rc 1 at step 2, before any build |
| Originals absent, flag not set (the script cut after step 2) | `NOT RUN: …`, and the script continues |

**Can a real gap hide?**

1. **A nickname that hides a real type. Shown by mutation.**
   - SYMBOLS.md writes `StackingMethod` for Charts' `MarkStackingMethod` and `AxisPosition` for `AxisMarkPosition`. Neither real name appears anywhere in the SYMBOLS.md files.
   - Removing `{namespace: Charts, english: MarkStackingMethod}` from the selection: **rc 0, still passes.**
   - Removing `{namespace: Charts, english: AxisMarkPosition}`: **rc 0, still passes.**
   - `ChartScrollableAxes` stands for `Axis.Set`, which is selected today but equally unguarded.
   - The hard-coded `NICKNAMES` set therefore special-cases three names, and in doing so it hides two real framework types from the check.
2. **An app that declares a name the framework also declares.** By G4 the token is then treated as the app's own.
   - Today 3 of the 9 app-own tokens are also framework names: `Content`, `Coordinator` and `Element`. They come from generic parameters and from the viewer's own `class Coordinator`.
   - Generic parameters are collected over all of an app's files. So a generic parameter named, for example, `Label` in one file would hide SwiftUI's `Label` for that whole app.
   - No such case exists today. This is the latent cost of G4's rule; record it.
3. **A type declared only in an interface the config does not list** becomes "unknown" and fails, unless it is a nickname. That is safe.
4. **A nested type written qualified** (`FileDocument.ReadConfiguration`) is split into tokens.
   - The nested token is satisfied by any selected `english` of that name whose namespace fits any of its declaring parents.
   - The qualifier written in SYMBOLS.md is not used to choose the parent. So `NSViewControllerRepresentable.Context` would be satisfied by `NSViewRepresentable.Context` once the outer type is selected.
   - This is minor; the outer type is still required.
5. **Lower-case and non-backticked mentions** are not counted, as before. This rule is no narrower than the locked one.

## 3. `W07.2.sh`: the language modes

**Same rules as the locked `W07_9_LanguageMode` tests?** Yes.

| Case | Script | Tests' rule | Same |
|---|---|---|---|
| `-language-mode N` | read | read | yes |
| `-swift-version N` | read when `-language-mode` is absent, major version | the same | yes |
| no flags line | states no mode | states no mode | yes |
| `clang:` part | skipped | states no mode | yes |
| several interfaces in a group | lowest stated mode | lowest | yes |
| nothing stated | 6 | 6 | yes |

The script reads the header comment lines of each `sdk:` and `file:` item.

**`Package.swift` parsing.** The script reads it through `swift package dump-package` JSON, not by text. So multi-line `swiftSettings` and other settings beside the mode are handled correctly.

**Mutations** (each on a fresh copy, with `dump-package` regenerated):

| Mutation | Result |
|---|---|
| Unmutated | rc 0: `language modes …: ״גיך 5, ״אָביעקטיוו־צע 6, … ״אַרגומענט־צעגלידערער 6` |
| `Package.swift` setting of `״גיך` removed | rc 1: `manifest 5, Package.swift 6, interfaces 5` |
| Manifest `languageMode: 5` removed for `״גיך` | rc 1: `manifest 6, Package.swift 5` |
| Observation's interface header changed to `-language-mode 6` (via a `file:` item) | rc 1: `… interfaces of its framework 6` |
| The same with `-swift-version 6` | rc 1, the same |
| Two `.swiftLanguageMode(.v5)` on one target | rc 1: `sets the language mode … more than once` |
| Multi-line settings with `.define` and `.enableUpcomingFeature` beside the mode | rc 0, as it should |
| `.swiftLanguageMode(.v5)` on the non-wrapper target `gikh` | rc 0. The script does not check non-wrapper targets or the umbrella. |

The last result is outside D-0061 item 1, which speaks of wrapper modules. It is acceptable, but D-0063 should note it.

## 4. Is anything weakened, or does either script assert more than was decided?

**W07.2: not weakened.** It only adds checks, and the checks are exactly D-0061 item 1.

**W07.5: not weakened against the locked script.**
- The locked rule required every upper-case backticked token to be a selected name.
- Run on today's apps, the locked rule fails with 11 false alarms. In every recorded run it was skipped.
- The new rule is strictly narrower in the way G4 prescribes. It newly fails under `GIKH_SAVE_EVIDENCE`.

**W07.5 asserts slightly more than G4 says:**
- the namespace fit;
- failure on unknown names.

Both are sound, but they are additions that D-0063 must record.

**The `NICKNAMES` exemption is the one real weakness.** It is a hard-coded exception, and in two cases it lets real gaps pass (see 2.1).

## Fix before applying

1. **Replace the hard-coded `NICKNAMES` set with a mapping from each nickname to the real type it stands for.**
   - Example: `{"StackingMethod": "MarkStackingMethod", "AxisPosition": "AxisMarkPosition", "ChartScrollableAxes": "Axis.Set"}`, each with the namespace it must have.
   - The script should then require the mapped real name, with its fitting namespace, like any other counted token.
   - With that change, removing `MarkStackingMethod` or `AxisMarkPosition` from the selection fails.
   - Better still is to correct the three names in the apps' SYMBOLS.md, if those files may be edited, and drop the exception. Either way, the mapping or the correction must be recorded in D-0063, not left as a bare allow-list.
2. **Optional and cheap:** when a token is written qualified (`A.B`), choose B's parent from A instead of accepting any declaring parent.

## D-0063 must record

- The G4 rule as implemented, together with its two additions (the namespace fit, and failure on unknown names) and the placeholder rules.
- That a token the app declares, including a generic parameter anywhere in the app, is treated as the app's own even when a framework declares it too. Today that applies to `Content`, `Coordinator` and `Element`.
- The nickname handling, after the fix above.
- That step 2 prints `NOT RUN` and passes unless `GIKH_SAVE_EVIDENCE` is set.
- For W07.2: the three-way equality applies to wrapper targets only. A clang-only group counts as mode 6. ArgumentParser and ObjectiveC are mode 6.

## SHA-256

| File | Before (locked, `Tests/tests.lock`) | After (proposed) |
|---|---|---|
| `scripts/checks/W07.5.sh` | `82c6e1eff523f54411488b12fbb150d7c422b9f81e0aa1333e6694493e2ef31d` | `7d1eb70c52d859bf239b8d318e60355e865886dabdcc4f25436ba2019015e61d` |
| `scripts/checks/W07.2.sh` | `35a6ca59bef9ee30e3c5de0fdde75e45ea2f41a2c8a759ee0749e7fb5e6b3388` | `7b4477991273ab09c586ce77a563e64b3ffca35bb1d5e5b997a844510ea5ad76` |


<!-- first-part verdict: AGREE WITH FINDINGS — both corrections are sound and nothing is weakened; but W07.5's hard-coded NICKNAMES lets the real types MarkStackingMethod and AxisMarkPosition be removed from the selection unnoticed (shown), so map each nickname to its real type (or correct SYMBOLS.md) before applying, and record the additions to G4 in D-0063 -->

## Second part: the correction

Scope: the corrected `scripts/checks/W07.5.sh` (`0787b7bc…`), diffed against the version reviewed above (`7d1eb70c…`). `W07.2.sh` is unchanged at `7b447799…`. I reran the step-2 Python, extracted from the new script, on scratch copies:
- a fresh copy of `.mode-a` (`modea2/`);
- scratch selections (`t-*/`);
- injected SYMBOLS.md lines (`mb-*/`).

### What changed

Only step 2 of `W07.5.sh` changed, and only these parts:
- the `NICKNAMES` comment and set are removed;
- qualifiers are collected per token (`quals`; generic arguments are stripped, and modules or group names do not count as a qualifier);
- the `A.B` filter of candidate declarations (`badqual`) is added;
- an unknown name now fails, with its file and token;
- the summary line no longer mentions nicknames.

Nothing else changed.

`.mode-a/charts/SYMBOLS.md` line 76 now reads `MarkStackingMethod.unstacked`, `AxisMarkPosition.leading` and `` `Axis.Set`: `.horizontal` ``. That file is untracked and not locked.

### Reruns of the corrected script

| Run | Result |
|---|---|
| Real `.mode-a` | rc 0: `228 framework type names are selected (9 … own)`. That is two more than before: `MarkStackingMethod` and `AxisMarkPosition`. |
| Selection without `MarkStackingMethod` | rc 1 |
| Selection without `AxisMarkPosition` | rc 1 |
| Selection without `FileDocument.ReadConfiguration` | rc 1 |
| Invented `FooBarWidget` | rc 1: `viewer/SYMBOLS.md: SYMBOLS.md names a type that does not exist: FooBarWidget` |
| App types `FileNode`, `Pane` | rc 0 |
| `FileNode.Body` | rc 1: `writes Body inside FileNode, but no configured interface declares it inside such a type`. A framework member written behind an app-type qualifier is a false alarm; see below. |
| **Selection without `SwiftUI.Axis.Set`** | **rc 0: passes** |
| **Selection without `SwiftUI.Edge.Set`** | **rc 0: passes** |
| **Wrong qualifier `Text.ReadConfiguration`** | **rc 0: passes** |
| **Wrong qualifier `FileDocument.Context`** | **rc 0: passes** |

So the nickname hole is closed. The new `A.B` rule, however, is **not sound as implemented**.

**Why the `A.B` rule fails.** It works on the union of qualifiers per token:
- If a token is written unqualified anywhere in any SYMBOLS.md, every qualified mention of it goes unchecked. SYMBOLS.md writes plain `Set` as well as `Axis.Set` and `Edge.Set`, so Swift's `Set` satisfies all three.
- If a token is written with several qualifiers, one correct qualifier hides a wrong one. `Text.ReadConfiguration` is hidden by `FileDocument.ReadConfiguration`, and `FileDocument.Context` by the other mentions of `Context`.

Today two real framework types can be removed from the selection unnoticed: `Axis.Set` and `Edge.Set`. A wrong qualifier passes whenever the same token is written correctly or unqualified somewhere else.

**The opposite fault.** A qualifier that is the app's own type triggers a false alarm. `FileNode.Body` is one example. Another is `Pane.ID` in `swiftui/SYMBOLS.md`, where `ID` is an associated type inherited from `Identifiable`. That one does not fire today only because of the union.

### Fix before applying (small and verified)

1. **Check each (token, qualifier) pair on its own.**
   - With no qualifier: any declaration of the token counts.
   - With qualifier A: only declarations whose parent path ends in A count. No such declaration is a `badqual` failure; no selected `english` fitting one is a "not selected" failure.
2. **Treat a qualifier that the app itself declares as no qualifier.** The member may be inherited from a protocol, as `Pane.ID` is.

I tried exactly this as a variant of the script's own Python. The change is about 10 lines; the diff is in `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/d0063-review/suggested-fix.diff`, applied to `step2pair2.py`. Results:
- the real run: rc 0, 228 names;
- removing `Axis.Set`, `Edge.Set`, `MarkStackingMethod` or `ReadConfiguration`: rc 1 each;
- `Text.ReadConfiguration` and `FileDocument.Context`: rc 1 each;
- app types: rc 0;
- `FooBarWidget`: rc 1.

Without fix 2, fix 1 alone raises a false alarm on the real apps (`Pane.ID`).

### W07.2.sh

Unchanged since my review. It is ready to apply.

### D-0063 must record

- The G4 rule as implemented, including its additions:
  - the namespace must fit the declaration's parent;
  - a name that no interface and no app declares fails, with no list of tolerated names;
  - the qualifier rule (after the fix: per qualifier, with qualifiers that are the app's own types counted as no qualifier);
  - the placeholder rules (a single letter with an optional digit, module and group names, and generic parameters of the same span's base type).
- That a name the app declares, including generic parameters anywhere in the app, is the app's own even when a framework declares it too. Today that covers `Content`, `Coordinator` and `Element`.
- That the three wrong names were corrected in `.mode-a/charts/SYMBOLS.md`, which is untracked.
- That step 2 prints `NOT RUN` and passes unless `GIKH_SAVE_EVIDENCE` is set.
- For W07.2: the equality holds for wrapper targets only; a clang-only group counts as mode 6.

### SHA-256

| File | Before (locked) | After (prepared now) |
|---|---|---|
| `scripts/checks/W07.5.sh` | `82c6e1eff523f54411488b12fbb150d7c422b9f81e0aa1333e6694493e2ef31d` | `0787b7bc1a7834a71286b6c508e2e1a3ce12837aba889e757a91a17d1b8df684` (needs the fix above; its hash will change) |
| `scripts/checks/W07.2.sh` | `35a6ca59bef9ee30e3c5de0fdde75e45ea2f41a2c8a759ee0749e7fb5e6b3388` | `7b4477991273ab09c586ce77a563e64b3ffca35bb1d5e5b997a844510ea5ad76` (ready) |


<!-- second-part verdict: DISAGREE — the nickname hole is closed, but W07.5's new A.B rule takes the union of qualifiers per token, so removing Axis.Set or Edge.Set from the selection, or a wrong qualifier such as Text.ReadConfiguration, still passes (shown); check each (token, qualifier) pair and treat app-type qualifiers as none (a ~10-line fix, verified on the real apps) before applying; W07.2.sh is ready -->

## Third part

Scope: `scripts/checks/W07.5.sh` is now `48126e05…`. `W07.2.sh` is unchanged (`7b447799…`). I ran the step-2 Python extracted from the new script (`d0063-review/step2c.py`) on the scratch copies used before:
- `modea2/`, a copy of `.mode-a` with the corrected `charts/SYMBOLS.md`;
- `u-*/`, selections with one item removed;
- `mc-*/`, copies with extra SYMBOLS.md lines.

### The diff

**Against my suggested fix** (`step2pair2.py`), there are three differences:
1. **Placeholders no longer record a qualifier.** `quals` is now recorded after the placeholder and module skips, so a placeholder records nothing.
2. **The rule for a plain token.**
   - When an interface also declares the token at top level, the plain mention is satisfied by any fitting declaration except those whose parent is a qualifier the same token is also written with. So a plain `Set` needs `Swift.Set`, not the `Axis.Set` item.
   - When the token is declared only nested, any declaration satisfies it.
3. **Reporting is per pair.** `badqual` and `missing` are keyed by `Q.token`, and the messages say so.

**Against the locked script.**
- Outside the step-2 block, the first 197 lines and everything after the heredoc are byte-identical.
- The step-2 block is the reviewed rewrite plus these changes.
- Nothing else changed.

### Reruns

| Case | Result |
|---|---|
| Real `.mode-a` | rc 0, 228 framework type names selected, 9 app-own |
| Removing `Axis.Set` from the selection | rc 1, `not selected: Axis.Set` |
| Removing `Edge.Set` | rc 1, `not selected: Edge.Set` |
| Removing `Swift.Set` | rc 1, `not selected: Set` |
| Removing `MarkStackingMethod` | rc 1 |
| Removing `AxisMarkPosition` | rc 1 |
| Removing `ReadConfiguration` | rc 1 |
| Removing `NSViewRepresentable.Context` | rc 1 |
| Removing `Namespace.ID` | rc 1, `not selected: Namespace.ID` |
| Removing `Swift.Identifiable.ID` | **rc 0**. See the stated limit below. |
| Wrong qualifier `Text.ReadConfiguration` | rc 1 |
| Wrong qualifier `FileDocument.Context` | rc 1 |
| Invented `FooBarWidget` | rc 1 |
| App-own `Book`, `Author`, `Book.ID`, in the swiftdata app that declares them | pass. The only failure is `Author.Body` → `Body`, see below. |
| App qualifier `FileNode.Body` | treated as a plain `Body`, so rc 1 `not selected: Body` |
| Protocol qualifier `View.Body` | rc 1 `not selected: View.Body` |
| `Configuration` and `ButtonStyle.Configuration` | rc 1, both not selected |
| `Font.Weight` and `NSFont.Weight` (a short name in two modules) | rc 0 |
| `Binding<Value>.Value` | rc 1, `Binding.Value does not exist`. `Value` is a generic parameter, not a declared type, so this is correct. |
| Three levels, `OverflowResolution.Strategy` | rc 1, `OverflowResolution` does not exist. See the member-call finding below. |

**Notes on these results.**
- Several failures are true positives, not false alarms: `Body`, `View.Body`, `Configuration` and `ButtonStyle.Configuration` are framework types that are not selected. The rule is behaving correctly.
- I found no false alarm on the real apps and none caused by the two extra changes.
- A token used both plain and qualified (`Set` / `Axis.Set` / `Edge.Set`, `ID` / `Namespace.ID` / `Pane.ID`) gives one requirement per qualifier, as intended.

### The stated limits

**A plain mention of a name declared only nested is satisfied by any of its declarations.**
- Removing `Identifiable.ID` passes, because `Namespace.ID` is selected and `ID` is written plain.
- This is acceptable: a plain `ID` does not say which `ID` is meant.
- D-0063 must record it.

### Finding: the rule is narrower than G4 for spans that contain a member call

The span filter `[A-Z][A-Za-z0-9_.<>, ?]*` drops every backticked span with parentheses or a colon. Examples:
- `AxisMarkValues.stride(by:)`
- `MarkDimension.ratio(_:)`
- `OverflowResolution.Strategy.fit(to:)`
- `PlottableValue.value(_:_:)`

That is 45 spans in the five SYMBOLS.md files. The type names in front of the member are never checked, although G4 counts every backticked upper-case token.

The filter is inherited from the locked script, so this is not a regression. But it hides real gaps today. I probed it with a variant that cuts a trailing `.member(…)` from the span before the filter (`d0063-review/step2d.py`; diff in `membercall-probe.diff`). The real run then fails with:
- `not selected: Angle`;
- `not selected: AxisMarkValues`;
- `not selected: MarkDimension`;
- and a wrong name in `charts/SYMBOLS.md`: `OverflowResolution`. The interface declares `AnnotationOverflowResolution`, which has a nested `Strategy`.

So three framework types the apps use are not selected, and one SYMBOLS.md name is wrong. The check cannot see any of them.

### Fix before applying (strongly recommended; otherwise a recorded follow-up)

Read the type prefix of member-call spans. This is the two-line probe above, or an equivalent: cut `.lowercaseMember(…)` and any trailing `(…)`, then apply the same rules.

Doing so will make step 2 fail until:
- `Angle`, `AxisMarkValues` and `MarkDimension` are selected, or recorded as not needed;
- `OverflowResolution` is corrected in `.mode-a/charts/SYMBOLS.md`.

That is selection and documentation work, not a lock change.

If the orchestrator applies the lock change without this fix, D-0063 must record:
- the span limit;
- the three unselected types;
- the wrong name;
- a task to extend the rule. That task would be another lock change of `W07.5.sh`.

### Ready to apply?

- `W07.2.sh`: yes.
- `W07.5.sh`: the pair rule is now right and complete for the spans it reads. Every case asked for behaves correctly, nothing else changed, and it is strictly stronger than the locked script.
- It is ready to apply as it stands. Applying it with the member-call fix is better.

### D-0063 must record

- The G4 rule as implemented:
  - namespace fit;
  - no list of tolerated names (an unknown name fails);
  - each (token, qualifier) pair checked on its own;
  - an app-type qualifier counts as no qualifier;
  - the plain-token rule (excluding the items of qualifiers the same token is also written with, when a top-level declaration exists; otherwise any declaration);
  - the placeholder rules.
- Its limits:
  - a plain mention of a nested-only name is satisfied by any declaration;
  - app declarations, including generic parameters, take precedence (`Content`, `Coordinator`, `Element` today);
  - spans with member calls are not read, unless fixed now, together with the gaps they hide.
- The SYMBOLS.md corrections made in the untracked `.mode-a`.
- That step 2 prints `NOT RUN` and passes unless `GIKH_SAVE_EVIDENCE` is set.
- For W07.2: the language-mode equality covers wrapper targets only; a group with only Clang parts counts as mode 6.

### Final SHA-256

| File | Before (locked) | After (prepared) |
|---|---|---|
| `scripts/checks/W07.5.sh` | `82c6e1eff523f54411488b12fbb150d7c422b9f81e0aa1333e6694493e2ef31d` | `48126e0589ca168da57600dcc7f8b093205799e1ea46fcd19a8b27fb28d636ce` |
| `scripts/checks/W07.2.sh` | `35a6ca59bef9ee30e3c5de0fdde75e45ea2f41a2c8a759ee0749e7fb5e6b3388` | `7b4477991273ab09c586ce77a563e64b3ffca35bb1d5e5b997a844510ea5ad76` |


<!-- third-part verdict: AGREE WITH FINDINGS — the pair rule is now right (every requested case verified, no false alarm on the real apps) and both scripts can be applied; but step 2 still skips the 45 member-call spans, which hide 3 unselected types (Angle, AxisMarkValues, MarkDimension) and a wrong SYMBOLS.md name (OverflowResolution); fix that now (recommended) or record it in D-0063 with a follow-up task -->

## Third correction

**Scope.** The prepared `scripts/checks/W07.5.sh` is now `81e3ce8a33eb3be1db16ccc6f329ea72bb4ada3aba515447ecf52c99757bc47a`. `W07.2.sh` is unchanged at `7b4477991273ab09c586ce77a563e64b3ffca35bb1d5e5b997a844510ea5ad76`.

**How I checked it.**
- I diffed the step-2 Python against the version of the third part (`48126e05…`). The first 197 lines and everything after the heredoc are byte-identical to the reviewed script.
- I ran the extracted step 2 (`d0063-review/step2e.py`) on scratch copies:
  - `modea3/` is a fresh copy of `.mode-a` that includes the corrected `charts/SYMBOLS.md`;
  - `v4/` is a scratch selection with the four types added;
  - `md-*/` are injection copies.
- No `swift build` is needed. Step 2 only reads files and calls `xcrun swift-synthesize-interface`. I did not touch `.worktrees/checks`, launch an app, or edit `bibliotek/selection.yaml` or any locked file.

### What changed

- A new `type_chain(span)` replaces the old full-match filter. It reads the type part from the start of a span: upper-case components, optional `<…>` generic arguments, joined by `.`.
- The type part counts only when it is followed by nothing, by `.`, by `(`, or by `?` or `!`.
- Spans that do not start with an upper-case letter are not read.
- One comment line was added.
- Nothing else changed.

### Is the exclusion of spans safe?

I compared the old filter and `type_chain` on every backticked span in the five SYMBOLS.md files.

**Spans that are now cut shorter (83).** All 83 spans the old filter read are still read. Some are cut to their type part, for example `Color.blue` → `Color` and `Edge.Set.horizontal` → `Edge.Set`. The only parts dropped are lower-case members, which were never counted as tokens. So no token is lost.

**Spans read for the first time: 160.** These are the member-call spans.

**Upper-case spans that are not read: 9.** For each, I checked whether its upper-case words are read in another span of the same file:

| Span | Words not read elsewhere |
|---|---|
| `USAGE:`, `ARGUMENTS:`, `OPTIONS:`, `Sources/` (×3), `Harness/main.swift` | none that are type names; these are prose and paths |
| `Error: …` | none |
| `TokenKind: String` | none |
| `NavigationSplitView { … } detail: { … }` | none |
| `AllCases.Index == Int` | `AllCases` and `Index` |

Both `AllCases` and `Index` are selected (`Swift.CaseIterable.AllCases`, `Swift.Collection.Index`).

**Conclusion:** the exclusion hides no real type today. The latent case is a future prose span of the form `Type: Other` or `A == B` that names a type mentioned nowhere else. In an injection test, `` `Foo: Bar` `` is not read. D-0063 should record this.

### Reruns

| Case | Result |
|---|---|
| Real `.mode-a` with the real selection | rc 1. Four types are reported not selected: `Angle` (SwiftUI), `AxisMarkValues` and `MarkDimension` (Charts), and `AnnotationOverflowResolution.Strategy`. This is the author's claim, confirmed. |
| Scratch selection plus those four items | rc 0: `all 244 framework type names are selected (9 … own)`. Confirmed. |
| Invented name in a call span, `FooBarWidget.make(_:)` | rc 1: the type does not exist |
| Invented nested type, `Color.Bogus.thing(x:)` | rc 1: `Bogus` does not exist |
| Wrong qualifier in a call span, `Text.ReadConfiguration.init(_:)` | rc 1 |
| App-own type in a call, `Book.init(title:)` (swiftdata) | rc 0 |
| Removing `Axis.Set`, `FileDocument.ReadConfiguration` or `AxisMarkValues` from the four-item selection | rc 1 each |

### Is the corrected SYMBOLS.md name true?

Yes. The SDK interface `Charts.framework/…/arm64e-apple-macos.swiftinterface` declares:
- `public struct AnnotationOverflowResolution {` at line 1408;
- `public struct Strategy {` inside it, at line 1410;
- `public static func fit(to boundary: …AnnotationOverflowResolution.Charts::Boundary) -> …AnnotationOverflowResolution.Charts::Strategy` at line 1412.

So `AnnotationOverflowResolution.Strategy.fit(to:)` is the true name. Today `AnnotationOverflowResolution` is selected and its nested `Strategy` is not.

### Consequence of applying

Once applied, W07.5 fails whenever `.mode-a` is present, and also under `GIKH_SAVE_EVIDENCE`. It keeps failing until `bibliotek/selection.yaml` gains the four types (or records them as not needed) and the library and manifest are regenerated. That is selection work, not a defect of the check.

### D-0063 must record

- The rule as implemented:
  - the type part of every backticked span that starts with an upper-case letter;
  - the (token, qualifier) pairs, with an app-type qualifier counted as none;
  - the plain-token rule;
  - namespace fit;
  - no list of tolerated names;
  - the placeholder rules.
- Its limits:
  - prose or path spans (`X:`, `X/`, `A == B`, `X { … }`) are not read;
  - a plain mention of a name declared only nested is satisfied by any declaration;
  - app declarations, including generic parameters, take precedence.
- The four types found (`Angle`, `AxisMarkValues`, `MarkDimension`, `AnnotationOverflowResolution.Strategy`).
- The SYMBOLS.md corrections made in the untracked `.mode-a`.
- That step 2 prints `NOT RUN` unless `GIKH_SAVE_EVIDENCE` is set.
- For W07.2: the language-mode equality covers wrapper targets only, and a clang-only group counts as mode 6.

### Final SHA-256

| File | Before (locked) | After |
|---|---|---|
| `scripts/checks/W07.5.sh` | `82c6e1eff523f54411488b12fbb150d7c422b9f81e0aa1333e6694493e2ef31d` | `81e3ce8a33eb3be1db16ccc6f329ea72bb4ada3aba515447ecf52c99757bc47a` |
| `scripts/checks/W07.2.sh` | `35a6ca59bef9ee30e3c5de0fdde75e45ea2f41a2c8a759ee0749e7fb5e6b3388` | `7b4477991273ab09c586ce77a563e64b3ffca35bb1d5e5b997a844510ea5ad76` |

VERDICT: APPLY
