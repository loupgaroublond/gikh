# Tasks 0204 and 0205: independent review of the implementation

Reviewer: claude-fable-5-2 (wrote none of it). Workspace `.worktrees/rev-0204`, on `zqzmpvpl`
(`18527ae8`); implementation diff `mnkszspu..zqzmpvpl`. Apple Swift 6.4.4, macOS SDK 27.3.
"Base tool" below is `gikh` built from a `git archive` of `a387fab4` in my scratch directory.

Probes are English programs: A→B, B→C with the report, C→B and B→A compared byte for byte, the
English program and Mode C (built as `T0193.outcomes` builds it) compiled and run, outputs compared.
Everything under "Findings" was run unless it says "read".

## Findings

### F1 (highest). Mode C compiles and calls the library's member instead of the program's own

The rule restores a label when the target's facts show no own declaration. A declaration of the
program that the facts cannot show, on a receiver that also has a library member of that name and
those labels, is then replaced by the library's member, and the compiler says nothing. §4.18 limit 4
names this as "not constructed". It is constructed here, two ways; the base tool gives the right
program in both.

**(a) Another module of the project.** Module `ZzLib` (converted as a target of its own):

```swift
extension Array {
    public func drop(while test: (Element) -> Bool) -> [String] { ["the program's own drop"] }
}
public func zzShow(_ x: Any) { print(x) }
```

and the program that imports it:

```swift
import Foundation
import ZzLib
let xs = [3, 1, 2]
zzShow(xs.drop(while: { $0 > 2 }))
```

| | Mode C of the call | prints |
|---|---|---|
| English | | `["the program's own drop"]` |
| base tool `a387fab4` | `xs.drop(בשעת: { $0 > 2 })` | `["the program's own drop"]` |
| this change | `xs.drop(while: { $0 > 2 })` | `[1, 2]` |

The only trace is the report row `4 26 untranslated … while בשעת`.

A second program of the same kind, with nothing unusual in it (an own sequence type that has its
own `drop(while:)`, used from another module):

```swift
// ZzLib
public struct Ring: Sequence {
    public var items: [Int]
    public init(_ items: [Int]) { self.items = items }
    public func makeIterator() -> IndexingIterator<[Int]> { items.makeIterator() }
    public func drop(while test: (Int) -> Bool) -> [Int] {   // drops from the end
        var rest = items
        while let last = rest.last, test(last) { rest.removeLast() }
        return rest
    }
}
// the program
let ring = Ring([5, 1, 2, 6])
zzShow(Array(ring.drop(while: { $0 > 4 })))
```

RESULT_M2

**(b) Another file under `--no-target-facts`.** The same extension and call as two files of one
target (`Lib.swift`, `main.swift`):

| | prints |
|---|---|
| English | `["the program's own drop"]` |
| this change, with the facts | `["the program's own drop"]` (the rule stands back) |
| this change, `--no-target-facts` | `[1, 2]` |
| base tool, `--no-target-facts` | `["the program's own drop"]` |

The implementation report says of the opt-out "the own members of the other file get English
labels: the documented nature of the opt-out, loud". It is loud only while the receiver has no
library member of that name and labels. The opt-out is known to change meanings elsewhere
(`T0145_2.withoutTheFactsTheSameSourceCompilesAndMeansSomethingElse`), so (b) is a new instance
of a recorded hazard; (a) is new: before this change no rule of B→C I know of made a
cross-module call silently mean the library's member when the build used the facts.

Inside one target with the facts I could not make the rule silent (see "What held").

### F2. An own member with a labelled variadic parameter is refused (regression, loud, not a recorded limit)

One file:

```swift
struct Bag { func zzq(items: Int...) -> String { "zzq \(items.count)" } }
print(Bag().zzq(items: 1, 2, 3))
```

Base tool: compiles, prints `zzq 3`. This change: `bag.zzq(items: 1, 2, 3)` with the declaration
`zzq(זאַכן:)`: `error: extraneous argument label 'items:' in call`, and a row
`untranslated … items זאַכן` that calls the program's own label a missing symbol.
`canCall` lets several unlabelled arguments stand for one **unlabelled** parameter only
(`variadic = !isTrailing && label == ["_"]`); after a labelled parameter the further arguments
find no parameter and the rule does not stand back. `zzq(items: 1)` and `zzq(from: 1, 2, 3)` with
`_ rest: Int...` are right. The declaration is in the same file, so nothing of limit 4 excuses it.

### F3. Loud regressions that are recorded limits (confirmed, for the record)

Each compiled with the base tool and is refused now; each also gets `untranslated` rows for labels
that are the program's own.

- An enum case with a payload in another file while any function of the target has the same base
  name: `enum Kind { case zzk(for: Int) }` and `struct Other { func zzk(with n: Int) }` in
  `Decls.swift`, `Kind.zzk(for: 12)` and `if case .zzk(for: let n) = k` in `main.swift`:
  `incorrect argument label in call (have 'for:', expected 'פֿאַר:')` (§4.18, fourth stand-back
  condition; choice 3).
- A nested type of another file through its outer type, `Outer.Zzn(for: 2)` (limit 4).
- Another module's own member, `Bag().zzq(for: 1)` with `Bag` in `ZzLib`: RESULT_M3

`callAsFunction` with labels through a property (`Outer().zzc(for: 1)`) is refused by the base
tool too (`cannot call value of non-function type`), so limit 4 is wrong to list it as something
that "compiled before the rule".

### F4. The stand-back for "dictionary 2 has the name" has no effect today and no test

`wrapped.contains(name)` can only be true for an ASCII Yiddish base name. The manifest has one
such name, `subscript` (883 entries read), which is never a member name after a dot. Mutant R1
(condition removed) survives the seven suites. Harmless; the doc presents it as a working
condition.

### F5. Minor

- The task field of the new rows is empty, so `scripts/examples/fallbacks.py` adds, besides
  "N untranslated fallbacks", the line `class untranslated: task '' has no file tasks/-*.md`
  (run on a probe; see "The report rows"). An app with such a member fails either way, as the
  implementer says; the second line misleads.
- `FallbackUse.fallbackClass`'s comment lists the classes again and still leaves out
  `enum-case-pattern`'s siblings added later? (read only; not checked further).

## What held (item 1, one target, with the facts)

MUTATION_AND_REST
