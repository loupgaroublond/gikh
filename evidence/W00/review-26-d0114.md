# Review 26: lock change D-0114, the W08 goldens under `Tests/Fixtures/W08/apps/`

Reviewer: reviewer-d0104 (independent; did not write the change; reviewed these goldens for D-0108).
Date: 2026-12-01.

- Current: main checkout at `d5c78a8`, 57 golden files.
- Proposed: 28 files under `…/tmp/lockchange-d0114/Tests/Fixtures/W08/apps/`. Fingerprint of the set
  as reviewed (`find . -type f | sort | xargs shasum -a 256 | shasum -a 256`, run in
  `lockchange-d0114/`): `d2651ea10a5a4dc3f3a9db1855f532a86f9310fba5946059ae280abae0884d74`.
- The other 29 are unchanged; no file is added or removed.
- Method: plain `diff` of all 28 files, every scan diff read; `cmp` against the live files;
  `shasum` of `.mode-a`. No builds or check runs: that W08.1 and W08.3 pass against the proposed
  files is taken from `verify-gen2.log` (two `PASS` lines).

## 1. Is every changed line explained? Yes, with one remark on the cli's `scan.diff`.

**Cause 1, configuration copies (15 files: three in each app).**

| file | lines | against the live file at the head |
|---|---|---|
| `config.yaml` | +2, −1 | identical to `bibliotek/config.yaml` in all five apps |
| `selection.yaml` | +5, −0 | identical to `bibliotek/selection.yaml` |
| `manifest.yaml` | +10, −0 | identical to `bibliotek/manifest.yaml` |

- `config.yaml`: the Foundation group's modules gain `_DarwinFoundation1`, and one interface line
  for it is added.
- `selection.yaml`: `ArgumentParser.Flag init(wrappedValue:name:help:)`,
  `ArgumentParser.Option init(wrappedValue:name:parsing:help:completion:)`, `Foundation sin(_:)`,
  `Foundation.NSRange init(_:in:)`, `SwiftUI.App init()`.
- `manifest.yaml`: one input line (the new interface); six entries (three `Flag` initializers, one
  `Option` initializer, `sin(_:)`, `NSRange init(_:in:)`); `SwiftUI.App init()` in `unwrapped` with
  `no-rename-needed`; one `deprecated` overload of the `Option` initializer in each of
  `unwrappedOverloads` and `incompleteFamilies`. Nothing removed. (The tests author predicted +11;
  it is +10, and the copy equals the live file, which is the rule.)
- Not changed, as required: `macros-and-selectors.yaml` and the three lexicon files; the current
  copies of all four still equal the live files, in every app.

**Cause 2, scan outputs (13 files).**

| app | table and yaml | summary | `scan.diff` |
|---|---|---|---|
| cli | unchanged | 148 symbols, 147 covered, 1 untranslated (unchanged) | 5 new `-` lines (the five items) |
| swiftui | `SwiftUI.App init()`: `untranslated … not-selected` becomes `covered … no-rename-needed` | 270/1 becomes 271/0; SwiftUI 217/1 to 218/0 | 1 `+` gone, 4 new `-` |
| charts | `? sin(_:) unresolved` (4 uses) becomes `covered Foundation sin(_:) … wrapped`; the `?` group goes; `App init()` as above | 265/2 becomes 267/0; Foundation 30 to 31; SwiftUI 123/1 to 124/0 | 1 `+` gone (`App init()`), 3 new `-` |
| swiftdata | `App init()` | 211/2 becomes 212/1; SwiftUI 118/1 to 119/0 | 1 `+` gone, 4 new `-` |
| viewer | `Foundation.NSRange init(_:in:)` becomes `wrapped`; `App init()` | 242/2 becomes 244/0; Foundation 42/1 to 43/0; SwiftUI 95/1 to 96/0 | 2 `+` gone, 3 new `-` |

- The large line counts in three tables (swiftui 273, charts about 270, viewer 247 lines) are
  padding only. Once an app has no `untranslated` row left, the first column is as wide as
  `covered`, five characters narrower, and every row shifts. With the gap after the first word
  squeezed, exactly 6, 12 and 10 lines differ, and they are the rows above. swiftdata keeps an
  untranslated row (`print`, variadic) and its table keeps its width.
- Symbol totals do not move; every count moves towards covered; no symbol becomes untranslated.
  charts loses three lines (the `?` heading, its row, a blank) and gains the `sin` row; its yaml
  loses two comment lines and gains one real item.
- After the change no app has a `+` line, and the only untranslated rows left are `print` in cli
  and swiftdata.
- Uses agree with the sources: `sin(` four times in the charts app's `WeatherStore.swift`;
  `NSRange(token.range, in: text)` once in the viewer.
- The changes are those predicted in `evidence/W07/gen2-tests-report.md` §8.

**Remark on the cli.** Its two new ArgumentParser `-` lines do not mean "selected and not used".
The cli uses both initializers (seven `@Flag`/`@Option` properties with initial values in
`Commands.swift`); the index gives those calls the implicit role and the scan skips implicit
occurrences by rule (tests report §3 cause 1). So the golden pins the scan's known blind spot, as
it did before for every other implicit call, and the lines are explained. The consequence is worth
a follow-up outside this change: a `-` line cannot be read as "safe to remove from the selection",
and the same blind spot is why these two were never reported missing.

**Cause 3, `sources.sha256`.** Not in the proposal. The five current lists verify against
`.mode-a` in full: 7/7, 8/8, 8/8, 10/10, 11/11.

## 2. Is anything unexplained? No.

No line outside the three causes; no row disappears except the charts `?` group, whose one symbol
reappears under Foundation.

## 3. Does anything get weaker? No.

The same 57 files are compared. Tables and yaml pin the same symbols (charts one more real yaml
item). The scan diffs pin 5, 4, 3, 4 and 3 more `-` lines. The configuration copies remain
byte-for-byte copies of the live files.

Scratch: nothing was written.

VERDICT: APPLY
