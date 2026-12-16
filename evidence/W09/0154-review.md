# Review of the proposed lock change of task 0154 (W08.1 goldens of the cli)

Independent reviewer, one round. Workspace `.worktrees/t0154`, working copy on top of `qmnzyuos`
(the HOLD companion change). Scratch: the job's `tmp/rev-0154/` (deleted at the end).
Mode A used: a scratch copy of `.mode-a` (rsync without `.build`/`DerivedData`) with
`evidence/W09/0154-proposed-lock-change/mode-a-Commands.swift.diff` applied (`patch -p2`; the
only file differing from the real `.mode-a` is `cli/Sources/Commands.swift`). `fixtures.diff`
applied in the working copy; the four patched files `cmp`-equal the proposal's copies under
`evidence/W09/0154-proposed-lock-change/Tests/`.

## Finding 1 (blocking): W08.1 fails with the proposal as made

`NO_COLOR=1 GIKH_MODE_A_DIR=<copy> scripts/check.sh --only W08.1` (10:13–10:17Z):

```
FAIL W08.1 ... — anchor 'Swift.CaseIterable allCases' of apps/cli/anchors.txt is not a row of the scan table
```

(The LOCK, LOCK-PINNED, LOCK-AFTER lines fail too, as they must while the fixtures are unapplied
in the manifest; not counted.)

`Tests/Fixtures/W08/apps/cli/anchors.txt` is a fifth locked fixture of W08.1, which the lane did
not look at: its last line is `Swift.CaseIterable allCases`, an anchor taken from experiment E8
(`docs/w08-test-plan.md` §2.2 step 6: "every line of anchors.txt is a row of the table output").
The edit removes exactly that row from the cli's scan. The README's claim that "the only
differences are the hash of `Commands.swift` and the four symbol rows" holds for the outputs it
compared, but W08.1 "was not run as a whole" (report §5), and step 6 is where it breaks.

So the proposal is not what it claims (W08.1 would fail after landing it), and making it pass
needs a further change of a locked file: dropping an anchor that a pinned experiment put there,
which weakens W08.1 (the anchor exists to prove the real scan lists a requirement reached
through a conformance). That is the kind of loosening task 0154's decision said to avoid.

Confirmed by a second run with `anchors.txt` minus that one line (scratch, restored afterwards):
the cli, swiftui, charts and swiftdata then pass every step of W08.1, and the run stops at the viewer
(finding 2). So dropping the anchor is the only thing between the proposal and a passing cli step.

## Finding 2 (not caused by this proposal; for the orchestrator): W08.1 already fails at the base

With the scratch Mode A identical to the real `.mode-a` for the viewer (`diff` of the hashes: none),
W08.1 fails on `Mode A sources of viewer changed since the goldens were made`:
`Harness/main.swift` hashes `3955a990…` in `.mode-a/viewer` (file modified 2026-12-16T07:01Z) and
`8644d3e9…` in `Tests/Fixtures/W08/apps/viewer/sources.sha256`. The edit is task 0150's (change
`rkwsnsup`, an ancestor of `qmnzyuos`: "the original in .mode-a/viewer reworded"), which changed the
viewer original without the W08.1 lock change that this proposal correctly recognised it needs.
W08.1 is red at the tip whatever is decided here; the viewer's `sources.sha256` needs the same kind
of reviewed lock change (only the hash line: the harness is a comment edit, its scan is presumably
unchanged, to be shown by W08.1 itself).

## What was run (scratch Mode A = `.mode-a` + the proposed edit; fixtures.diff applied)

| Run | Result |
|---|---|
| `check.sh --only W08.1` | FAIL: anchor `Swift.CaseIterable allCases` (finding 1). LOCK lines fail as expected (fixtures not in the manifest): not counted |
| same, `anchors.txt` without that line | cli, swiftui, charts, swiftdata pass all steps; FAIL at viewer (finding 2) |
| `scripts/checks/W09a.1.sh` … `W09a.10.sh`, `W09a.12.sh`, one at a time | all PASS (W09a.2 normal mode reads committed evidence) |
| `GIKH_REBUILD=1 GIKH_EVIDENCE_OUT=<scratch> W09a.2.sh` | PASS: English cli built (BUILD SUCCEEDED), its fresh transcript `cmp`-equals `Examples/cli/mode-a/expected-transcript.txt` |
| `GIKH_EVIDENCE_OUT=<scratch> W09a.8.sh` | PASS: Yiddish cli built; transcript byte-equal to `Examples/cli/expected-transcript.txt`; Q19 passes (123 names, 183 lines, 1 JSON block) |

The W09a checks were run as `bash scripts/checks/W09a.N.sh` (the lane's way), not through
`check.sh --only`, because `--only W09a.1` also selects W09a.10–.12 including W09a.11, which was
not to be run. At the end `jj restore Tests`; `jj diff --stat Tests scripts` is empty.

## Point 2: the four fixture files

The check's own run is the regeneration: in the W08.1 run the cli passed steps 2 and 5 (hash,
table, yaml, diff, each `cmp`) and failed only at step 6, and the patched files are `cmp`-equal to
the proposal's copies. The scan loses exactly `BidirectionalCollection.joined(separator:)`,
`CaseIterable.allCases`, `RawRepresentable.rawValue`, and `Collection.map(_:)` goes 3 → 2; in
`scan.diff` exactly those three move to "selected, unused". Nothing else changes; the other three
apps checked (swiftui, charts, swiftdata) still pass. The remaining `joined(separator:)` in
`StringProcessing.swift:42` resolves to another declaration and is unaffected. **But the set of
files is incomplete: `anchors.txt` is the fifth (finding 1).**

## Point 3: `Commands.gikh`

`gikh to-yiddish <scratch Mode A>/cli/Sources -o … --project <empty> --module TextTool` ("7 files,
0 names stay English; untranslated words: none"), then `gikh fmt`: all 7 files `cmp`-equal the
committed `.gikh` of `qmnzyuos`. `gikh to-english Examples/cli/Sources` gives back the edited
`Commands.swift` byte for byte ("0 ambiguous places"). The only Latin letters left in
`Commands.gikh` are inside string literals (W09a.5 passes). The companion change's other files are
consistent: `evidence/W09/cli/transcript.txt` = `Examples/cli/expected-transcript.txt`; both
expected transcripts change only in the two `<style>` help lines; PROGRESS.md only the cli's
key-path count 2/2 → 1/1.

## Point 4: the wrap

Both builds, `פֿאַרוואַנדלען --help` (non-tty, width 80):

```
  <style>                 אין װעלכן סטיל צו שרײַבן די בוכשטאַבן פֿונעם טעקסט.
                          (values: upper, lower, title, sentence)
  <סטיל>                  אין װעלכן סטיל צו שרײַבן די בוכשטאַבן פֿונעם טעקסט.
                          (values: אױבערשט, נידעריקער, טיטל, זאַץ)
```

Stable: ArgumentParser (`HelpGenerator.swift`, `abstract + " " + "(values: …)"`, wrapped to 80
with indent 26) puts 26 + 48 = 74 columns of fixed prose on line 1; `(values:` (needs 9 more)
can never fit, and no derived name precedes the break. Line 2 is 65 columns: 15 spare before a
longer value list could wrap it. Margins of every help line of both transcripts (grapheme count):
the lines closest to a wrap (0–5 columns, e.g. the root help's `באַריכט` line, exactly at the
limit) are fixed prose after the fixed 26-column label column, identical in both builds; every
label is either short enough to share its line in both builds or long enough to take its own line
in both (`--excerpt-length <excerpt-length>` 35, `--אױסצוג־לענג <אױסצוג־לענג>` 29, both over 24).
No line is within reach of a wrap in only one build.

## Point 5: the cost, and the alternative

- `allCases`, `rawValue` stay used in other apps (charts: `City.allCases`, `option.rawValue.capitalized`;
  swiftdata: `ReadingStatus.allCases`, `var id: String { rawValue }`), so the corpus keeps them;
  only the cli (the ArgumentParser showcase) loses them, and with them its only `\.rawValue`
  key path (the cli's key-path fallbacks 2/2 → 1/1).
- `Examples/cli/SYMBOLS.md` lines 19, 30–32 would claim `joined(separator:)` (still true, other
  overload), `allCases`, `rawValue`, `\.rawValue` (no longer true). No check fails or passes wrongly
  from it: W07.5 reads only its upper-case type names (`CaseIterable`, `RawRepresentable` are still
  conformed to); W09a.1 reads CHECKLIST.md (passes). It would just be a stale claim.
- The anchor (finding 1) is the real cost: the proposal as made cannot pass W08.1 without deleting
  a pinned E8 anchor.

**The alternative, tried (one English build):** keep the lane's prose as the abstract and move the
list into `discussion:`, on the same single line 118:

```swift
    @Argument(help: ArgumentHelp("אין װעלכן סטיל צו שרײַבן די בוכשטאַבן פֿונעם טעקסט.", discussion: "די סטילן: \(CaseStyle.allCases.map(\.rawValue).joined(separator: ", "))"))
```

Results in scratch: `gikh to-yiddish` "0 names stay English" (`ArgumentHelp` → `״אַרגומענט־הילף`,
`discussion:` → `דיסקוסיע:`); xcodebuild BUILD SUCCEEDED, no warning; help (non-tty):

```
  <style>                 אין װעלכן סטיל צו שרײַבן די בוכשטאַבן פֿונעם טעקסט.
                          (values: upper, lower, title, sentence)
        די סטילן: upper, lower, title, sentence.
```

(that run had a trailing `.`; see the caution below). The discussion is printed on its own line
at indent 8, about 48 columns: 30+ spare, so it does not wrap in either build. The scan with the
pinned W08 inputs: all eight anchors hold; `allCases`, `rawValue`, `map` ×3, `joined(separator:)`
stay; it gains two rows, `ArgumentParser ArgumentHelp` (type) and
`ArgumentHelp.init(_:discussion:valueName:visibility:argumentType:)`, listed `untranslated …
not-selected` only because the pinned W08 selection predates them (150 symbols, 3 untranslated).
So it also needs the four-file lock change (hash, table, yaml, diff), but **not** the anchor, and
the cli gains a new ArgumentParser symbol instead of losing three.

Caution for whoever does it: write the discussion **without a period right after the last value**.
`transcript_names.py` does not replace a name followed by `.` (`(?![A-Za-z0-9_./:-])`), so
`sentence.` would stay English in the derived transcript and W09a.8 would fail on that line. The
Yiddish build of the alternative was not run (it needs the whole conversion; more than one build).

**Recommendation: the `discussion:` alternative.** It fixes the wrap as robustly as the proposal
(same abstract), keeps the anchor and the three showcase symbols, keeps SYMBOLS.md true, and adds
an `ArgumentHelp` use. Its cost is the duplicated value list (once as `(values: …)`, once in the
discussion), which is cosmetic. The proposal as made, by contrast, needs a pinned anchor deleted.

## Point 6: accepting the regenerated expected transcript (`uykmtpkk`, superseded in `qmnzyuos`)

Sound. W09a.8 ties it twice: byte-equal to a fresh run of the Yiddish build, and (Q19) equal line
by line to `Examples/cli/mode-a/expected-transcript.txt` with derived names replaced, where that
English file is itself byte-equal to a fresh run of the English build (W09a.2 with
`GIKH_REBUILD=1`, confirmed above). The name map is read from the app (A↔B alignment), every
replacement is listed, the `$ ` command lines are compared too (so `transcript.sh` is tied to the
English script), block and line counts must match, and the JSON exemption requires the same first
line, the same exit lines and a body that parses entirely as the same value. A wrong Yiddish output
in message text, order, exit codes, wrapping or line count could not be blessed.

What it would not catch: (a) differences only in runs of spaces or tabs inside a line, or trailing
whitespace (collapsed by design for column padding); (b) in a JSON block, key order and formatting
(compared as values by design); (c) a derived-name substitution applied to an output word that
merely equals a case or command name (listed in the report, not rejected); (d) a name adjacent to
`.`/`/`/`:`/`-` is never replaced, which can only make it fail, not pass wrongly; (e) whether the
derived Yiddish names are good words — that is the A→B map's business (W09a.3/.5), not Q19's; and
(f) behaviour the 22 commands do not exercise.

## Verdict

The proposal does what it says for the transcript (the wrap is gone, stably; `Commands.gikh` and
the fixtures are exactly what the tools produce), but it is not complete: with it, W08.1 fails on
the cli's pinned anchor `Swift.CaseIterable allCases`, and making W08.1 pass would need a fifth
locked file changed by deleting an E8 anchor, i.e. weakening the check. Redo it with the
`discussion:` form above (no period after the last value): regenerate the cli's four W08.1 fixtures
by W08.1's own steps with `anchors.txt` untouched, convert the cli again, renew the English
evidence and both expected transcripts, keep PROGRESS.md's key-path count at 2/2, and bring it back
for review together with the viewer's `sources.sha256` (finding 2), so that W08.1 is shown passing
as a whole.

VERDICT: REJECT
