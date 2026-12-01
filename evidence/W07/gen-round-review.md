# Review of the generator round (A: tasks 0110, 0125, 0127) and the scan fix (B: task 0130 F2)

Reviewer: reviewer-gen, independent. Workspace `.worktrees/review-gen` at `486d64c1`. Scratch
`/Users/yankee/.claude/jobs/7b2fa5e1/tmp/review-gen/` (probes and their outputs: `a/` SDK pairs,
`fx/` and `fx2/` constructed families, `b/` scan stores, `fam.py`, `skiprule.py`, `a/dup.py`).

STATE: finished. One build (`swift build --product gikh`, `--product ביבליאָטעק`); the suite and
the SDK `gikh bridge --generate` were not rerun. Three runs of `gikh bridge --generate` on
two-symbol fixtures in scratch (seconds each). No command was refused except one read-only
pipeline that a safety check misread as a removal; I resent it in plain form.

## Findings, most important first

| # | Part | Mark | Finding |
|---|---|---|---|
| F1 | B3 | should-fix | The syntactic scan now hides a framework static member whenever the project declares that name anywhere, a local or a parameter included |
| F2 | A1/A2 | should-fix | D-0084 item 5's "fewest parameters" lets a Yiddish call take a sibling silently; reproduced in a constructed family, absent from today's library |
| F3 | B1 | should-fix | A complete store is refused when an unbuilt `.swift` file shares a top-level directory with built ones, and there is no way to tell the scan to leave a path out |
| F4 | A3 | note | Fourteen more wrappers forward to a sibling of the declaration they name (the class of task 0122); no call changes meaning |
| F5 | A1 | note | Two `deprecated` gaps flip silently to a sibling with the same effect; every other recorded gap I probed is a compile error |
| F6 | B1/B2 | note | By the rule, a store that lacks a whole top-level directory passes; the audit's stated cost is real |

### F1 (B, should-fix): an own name of any kind hides a framework static member

`Sources/GikhCore/SyntacticScanner.swift:288-290` (`isFrameworkMember`) drops `T.member` when
`declared` contains `member`. `declared` is every name the project declares: stored properties,
parameters and locals too (D-0107 choice 6). Before the fix these rows were reported.

Reproduction (`b/p6/a.swift`, scan without `--built`):

```swift
import SwiftUI
struct Recipe { var title: String; var standard = 1 }
func f(current: Int) -> Int { let now = current; return now }
let a = Font.title
let b = UserDefaults.standard
let c = Calendar.current
let d = Date.now
let e = Double.pi
```

Member rows printed: `?.Double pi` only. With the four own names renamed (`b/p7`), the rows are
`?.Calendar current`, `?.Date now`, `?.Double pi`, `?.Font title`, `?.UserDefaults standard`.
So a model with a `title` property hides `Font.title` from the scan, and the summary goes from
12 symbols to 8 without a word. Names such as `title`, `standard`, `current`, `now`, `shared`,
`default` are common in app code.

The locked tests need by-name matching only for members declared in an extension (one case
reaches a protocol extension's static member through a conforming type). A narrower set — names
declared as members of an `extension`, or as `static` members — should pass them and remove
most of the loss. I did not test that change. The initializer half is by type and labels and is
tight: it hides a framework initializer only when an own extension of the same type name has
exactly those labels.

### F2 (A, should-fix): the "fewest parameters" stand-in is wrong for a concrete overload beside a generic one

`Sources/GikhCore/BibliotekFamilies.swift:361-364`: the overload English takes is assumed to be
the one with the fewest parameters; when that one is not reachable without a label the rule
does nothing. A concrete overload with more parameters beats a generic one in English, so the
rule looks at the wrong winner.

Reproduction (`fx/`: `Kit.swift`, selection `Kit.Shown init(_:slot:size:)`, generated with the
built `gikh`, compared as W07.9 does):

```swift
public struct Shown {
    public init(_ value: Int, slot: Int = 0, size: Int = 0) {}
    public init<T>(_ value: T, slot: Int) {}
}
// func probe(_ i: Int)
Shown(i, slot: i)      // English: init(_:slot:size:)   s:3Kit5ShownV_4slot4sizeACSi_S2itcfc
Shown(i, שפאלט: i)    // Yiddish wrapper forwards to init(_:slot:)   s:3Kit5ShownV_4slotACx_Sitclufc
```

The generated wrappers: `init(_:שפאלט:גרייס:)` is `@_disfavoredOverload` (item 2 b), the generic
`init<T>(_:שפאלט:)` is not. With literal arguments (`Shown(1, slot: 2)`) both lines take the
concrete one; the flip needs a non-literal argument.

**Not in today's library.** `fam.py` lists every call shape that writes a Yiddish label and is
shared by a disfavored and a non-disfavored initializer wrapper. A wrapper disfavored by 2(b)
competes with a non-disfavored one in four families only: `AxisMarks` (`AxisMarkValues` against
an array), `AxisTick` (`AxisTick.Length` against `CGFloat`), `Query` (an array against a key
path) and `SortDescriptor` (the generic `init(_:order:)` against the `String` and `String?`
`init(_:comparator:order:)`). The first three cannot take the same argument. For
`SortDescriptor` English takes the `String` overload and so does Yiddish (pairs 7 to 9 below).
In the other families of that list the attribute comes from the original, so the wrappers rank
as the originals do.

### A2: the two choices of D-0106

- **Choice 2 (outermost concrete types).** I found no family where it gives the wrong answer,
  in the manifest or constructed. The un-narrowed rule would have marked only the two
  `SwiftData.Query` key-path wrappers; an array and a key path share no argument, so leaving
  them unmarked is right. Three constructed attempts did not flip (`fx/`, `fx2/`):
  `Panel(1, align: 2)` with `align: Int = 0` beside `align: Double, edges: Int = 0` (the open
  doubt of D-0106); the same with `2.0`; and `align: Double = 0` beside `align: CGFloat` called
  with a `Double` variable. In each the Yiddish call took the wrapper of the declaration English
  took. Not tried: a class beside its subclass, `String` beside `AnyHashable`.
- **Choice 1 (the skip rule by text).** Exactly the three `Slider` initializers. `skiprule.py`
  applies the rule's text to every declaration line with a closure default in the configured
  Swift interfaces of SDK 27.2 and `bibliotek/interfaces/ArgumentParser.swiftinterface`: three
  hits, SwiftUI interface lines 30622 to 30624, the lines the manifest records. The script is
  my own reading of the rule, not the generator's reader.

### F3 (B, should-fix): complete stores that are refused

Each store below has a unit for every file the build compiled; `gikh scan <project> --built
<store>` exits 2 with "incomplete" (`b/`, stores made with `swiftc -c`):

1. A file in the target's directory that the build leaves out (a template under
   `Sources/App/Templates/`, a file outside target membership, `exclude:` in a manifest):
   `no unit for Sources/App/Templates/new-file.swift`.
2. A build directory inside the project that is not a dot directory (`DerivedData/`, `build/`):
   a generated source there has a unit, a dependency checkout's test file beside it has none:
   `no unit for DerivedData/SourcePackages/checkouts/dep/Tests/t.swift`.
3. A symlinked source directory when the compiler was given the real path:
   `no unit for Sources/Shared/s.swift`. Given the link path, it passes.

A file holding only `#if false … #endif` gets a unit and passes. D-0103 and `docs/tooling.md`
§3.2.4 name one limit (two targets under one top-level directory) with the advice to scan the
built target's directory. That advice does not help cases 1 and 2, and the scan has no option to
leave a path out. None of the five example apps is laid out this way, so no check is affected.

### F4 (A, note): wrappers that forward to a sibling

`a/dup.py` reads the twelve wrapper modules' AST dumps and groups wrappers by the declaration
their body resolves to: 786 wrappers, 766 distinct targets. Beyond the two `iso8601` pairs of
task 0122 and the four `CGPoint`/`CGSize` properties (their first reference is the `CGFloat`
conversion of the type correction, not a wrong forward):

| Wrappers named for | Forward to |
|---|---|
| `ForEach.init(_:id:content:)` in the `TabContent` (2), `TableRowContent` and `Chart3DContent` extensions | the unconstrained `ForEach.init(_:id:content:)` |
| `Shape.fill(_:style:)` returning `some View`, and `Shape.fill(style:)` | `Shape.fill(_:style:)` returning `_ShapeView` |
| `Shape.stroke(_:lineWidth:)`, `Shape.stroke(_:style:)` | their three-parameter siblings with `antialiased:` |
| `InsettableShape.strokeBorder` (2 of 3) | `strokeBorder(_:lineWidth:antialiased:)` |
| `Font.system(size:weight:design:)` with non-optional `Weight` and `Design` | the overload with optionals |
| `URLSession.data(from:)` | `data(from:delegate:)` |
| `ShapeStyle.red`, `.white`, `.yellow` where `Self == Color` | `Color.red`, `.white`, `.yellow` |

Fourteen wrappers. The cause is the one of task 0122: the forwarding expression is an English
call, and where the named original is disfavored (or has a sibling with a defaulted extra
parameter) that call resolves to the sibling. An English call written the same way resolves the
same way, so I found no call whose meaning changes; pairs 17 to 19, 32 and 33 below and W07.9's
`fill` pairs agree. `fill(style:)`, `data(from:delegate:)` and the `stroke` siblings were added
by this round's completion. For task 0122's scope: its check should compare every wrapper with
its own original, not only `iso8601`.

### F5 (A, note): which recorded gaps are silent

D-0084 item 3 records own-rule gaps without withholding. Probed against the built library
(`a/p.swift`, `a/q.swift`; English and Yiddish lines compared by `decl_usr` as W07.9 does):

- **Silent, same effect:** `t.frame()` takes the deprecated `frame()` in English and the wrapper
  of `frame(width:height:alignment:)` in Yiddish (pair 6, the only "different" of 34). A
  `CommandConfiguration` call that writes the eight or nine labels of a deprecated initializer
  does the same by construction (not compiled); the call the cli app makes,
  `CommandConfiguration(commandName:abstract:)`, resolves alike in both.
- **Loud (the Yiddish line alone is a compile error):** `DragGesture(…: CoordinateSpace.global)`
  (disfavored original); `onChange(of:) { v in }` (deprecated; "expects 2 arguments");
  `List(0..<5, selection:) { }` and `ForEach(0..<5, content:)` (constant range; "requires that
  'Int' conform to 'Identifiable'").
- **The three unwrapped `Slider` initializers** take no call the apps write:
  `Slider(value:in:) {}`, `Slider(value:) {}`, `Slider(value:in:step:) {}` and the two forms
  without a label resolve to the old initializers in English and to their wrappers in Yiddish
  (pairs 1 to 5).

### F6 (B, note): what the rule lets through, and D-0107 choice 4

- A store with units for `Sources/` and none for a second top-level directory `Views/` passes,
  and `Date.now` in `Views/v.swift` is missing from the report (`b/p5`). This is D-0103's rule
  as written ("a target the build did not compile"); the W09.0 defect would have passed for an
  app whose last file sat alone in such a directory. The five apps keep their sources under one
  directory.
- Choice 4's cost is real: the audit collects its Mode C files from the index's occurrences,
  dot directories included (`Sources/gikh/ToolingCommands.swift:645-653`), while the
  completeness walk skips dot directories below `--compiled` (`:632`, `swiftFiles`). With
  `--compiled <package>` a plugin output in `.build` without a unit is not noticed. With
  `--compiled .build` the walk starts inside it and plugin outputs are checked, so W08.3's path
  checks what it should (read from the code; I did not run W08.3).
- The audit refuses on any Mode C file under `--compiled` without a unit in the located store:
  a stale plugin output (the implementer's own doubt), or a second build tree under `.build`
  with its own store. Not reproduced.

## What holds

**A1.** 34 English/Yiddish pairs against the built library, chosen where W07.9 does not look:
33 resolve to the wrapper of their English twin's declaration, 1 differs (F5). They cover
`Slider` (5), `SortDescriptor` (4), `DragGesture` (2), `withAnimation` (2), `onTapGesture` (2),
`gesture`, `joined` (3), `UserDefaults.set(_:forKey:)` with `Bool`, `Int`, `String`, `URL` and
`Double` (each takes its own overload's wrapper), `UserDefaults.standard`,
`DismissAction.callAsFunction()`, `AxisMarks` (2), `AxisTick`, `String(localized:)`,
`overlay(alignment:) {}`, `stroke`, `NSAttributedString(string:)`. Completion repaired a real
change of meaning: `SortDescriptor(\Item.name, order: .forward)` takes
`init(_:comparator:order:)` over `KeyPath<_, String>` in English (localized comparison), which
had no wrapper while only `init(_:order:)` was selected.

**A3.** `unwrapped`: 23 `no-rename-needed` and the variadic `print`; nothing withheld for words.
`unwrappedOverloads` (36) and `incompleteFamilies` (44) agree with the SDK lines I read (the
constant-range `List` and `ForEach`, the three `Slider`, the variadic SwiftData ones, the
deprecated four). `gikh bridge --families` ends `44 overloads in incomplete families:
disfavored-original 25, variadic 6, unsupported-feature 9, deprecated 4`. No cross-import
overlay of a configured module is missing from the config (only SwiftData has overlays; the
SwiftUI one is configured).

**A4.** `bc117105` changes `lexicon/suggested.yaml` (+68) and `lexicon/candidates.yaml` (+92),
no line removed. `lexicon/canonical.yaml` is
`8fd811ad667848c731f0140d97060635ada2cd00184f118d85a7e72348a49c6e`. Ten suggested entries
(`criteria, indicators, neutral, ticks, kinds, defaults, autoclosure, discardable, unknown,
damping`): no Latin letter in a word, variant or alternative; no Yiddish word or variant shared
with an entry of another English word in canonical or suggested; no English word entered twice.

**B1.** `IndexStoreCompleteness.missing` is D-0103's rule as amended, and "has a unit" is read
from the units' main files. `Package.swift`, dot directories and empty files behave as decided.

**Docs.** `docs/bibliotek-generator.md` §7.1a, §6.3 and `docs/tooling.md` §3.2.4 say what the
code does, approximations included.

## Not checked

Sense choices of added overloads (D-0106 choice 3); trailing-closure shapes beyond the forms
above (a generic, non-function last parameter taking a trailing closure is not a shape in
`shapeParameters`; no family in the library seemed to depend on it, and I did not construct
one); declarations with more than 14 optional parameters; rule H2 (task 0131).

## Housekeeping

Deleted: the workspace's `.build`, the scan probes' symbol-graph cache, the object files,
modules and AST dumps in scratch. `du -sh`: workspace 24M, scratch 9.5M. The only file I added
is this report. `jj` was used read-only (`diff`, `status`). No spurious build failure.

VERDICT: AGREES WITH FOLLOW-UPS
