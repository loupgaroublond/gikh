# W09 B→C (P7 to P12, tasks 0120 and 0124): independent review

Reviewer: reviewer-btoc (claude-fable-5-2). Workspace `.worktrees/review-btoc` at 73138fdd.
Reviewed: `jj diff --from 87bd0e84 --to 1e27a13d` for `Sources/`, `Plugins/`, `bibliotek/`, `docs/`.
One `swift build` in the workspace (43 s, clean). Probes: English Swift in scratch, converted with
`gikh to-yiddish`, then `gikh target-facts` + `gikh to-hybrid --target-facts --fallback-report`,
and `gikh compile <dir>`; probe sources are in `$CLAUDE_JOB_DIR/tmp/review-btoc/p1`, `p2`, `p4`.
The whole suite was not rerun. The plugin was reviewed by reading only (no second build).

## What holds

- **Generator (question 4).** `bibliotek/manifest.yaml` changes on exactly 17 lines, each a
  protocol type entry gaining `parents:` and nothing else; `grep -c 'parents:'` gives 17.
  `Generated/CompiledBibliotek.swift` has the same 17 lines plus the four dictionary-5 sections
  and their comment. The reader accepts `parents:` only on type entries and checks each
  namespace; the writer emits it only when not empty.
- **Requirement signatures (P7 a to c).** `path(in רעקט:)`, a label without an internal name
  (`path(in אין:)`, `body(content אינהאַלט:)`), an overload with other labels left Yiddish, and
  `var body`: all as §4.8 says. Rows carry task 0092.
- **P7 d, the cases the tests do not pin that are right:** `if let X = other { X }`, `for X in`,
  a closure parameter, `catch let X`, `guard let other else { return X }`, `var v = X`, the
  memberwise label, `self.X = …`.
- **P8.** `catch let טעות`, `willSet(נײַ־ווערט)`, `didSet(אַלט־ווערט)`, `set(נײַ־ווערט)`; `get`
  untouched; inserted only when the body refers to the name, so `didSet` keeps its meaning.
- **Round trip.** C→B of every probe's Mode C (inserted labels, bindings, all rewrites) gave the
  Mode B back byte for byte (`cmp`).
- **Prepass and plugin (question 3), by reading.** One prepass command per target with the stamp
  as its only declared output; every per-file command lists the stamp as an input, so the
  prepass runs first and a file is converted again when the facts change. Both files are written
  only when their content differs, so an edit that leaves the facts alone does not reconvert the
  other files. The fallback files are inputs of the prepass. Both outputs are in the plugin work
  directory; `gikh target-facts` writes nothing else. Not shown by a build here; the check the
  implementer asks for (non-empty facts, SwiftPM and Xcode, plan R13) is still owed.
- **Report (question 5).** Every token a rule of this diff wrote in English in the probes has a
  row with a task (0092, 0094, 0095, 0127, 0128, 0129), inserted labels included.
  `gikh fallbacks --check tasks`: `27 fallback entries checked, no problems`.
- **Tasks 0120 and 0124.** The facts carry `declared`, `own-member`, `own-case` as D-0088 says;
  the three contexts consult them; a module-qualified call is never skipped. The override
  insertion is the same code path as the requirement insertion. I found nothing against either
  task's criteria.

## Findings

### 1. must-fix: a binding does not shadow in the rest of its own condition list or in a `where` clause (silent change of meaning)

`Sources/GikhCore/ModeCRequirements.swift:366` (`guard`: the whole statement is excepted),
`:409` (`if`: only the body), `:412` (`while`), `:419` (`case`: only the statements, not the
item's `where`), `:425` (`catch`: only the body, not a catch item's `where`).

In a type with a renamed property (`id` of `Identifiable`):

```swift
struct Recipe: Identifiable {
    var id: Int
    func pick(other: Int?) -> Int {
        guard let id = other, id > 100 else { return -1 }
        return id
    }
    func match(other: Int?) -> Int {
        switch other {
        case let id? where id > 100: return id
        default: return -1
        }
    }
}
let r = Recipe(id: 1)
print(r.pick(other: 500), r.match(other: 500))
```

`swiftc` on the English: `500 500`. `gikh to-yiddish a -o b; gikh compile b -o viaB; ./viaB`:
`-1 -1`. Mode C reads `guard let אײַדי = other, id > 100` and `case let אײַדי? where id > 100`:
the second `id` is now the property. Same for `while let X = …, X …`, `if let X = …, X …` and
`catch let X as E where X.…` (seen in Mode C text). No compiler message.

The same function decides P8, so
`catch { if let error = other, "\(error)" == "" { … } }` gets `catch let טעות` although the body
never reads the implicit name: `warning: immutable value 'טעות' was never used`, an error under
`-warnings-as-errors`.

Fix: in a condition list, a binding shadows every later condition; a case item's and a catch
item's pattern shadows its own `where` clause. Tests first: none of this is pinned (tests report
§5, P7 d).

### 2. must-fix: the program's own protocol in another file is taken for the framework's (silent change of meaning)

`Sources/GikhCore/ModeCRequirements.swift:459` and `Sources/GikhCore/ModeCWriter.swift:324` pass
`file.declaredTypes`, the current file only. This is the implementer's first doubt; it is a real
defect.

`Model.swift`: `protocol Shape { var body: Int { get } }` and
`extension Shape { var body: Int { 1 } }`. `main.swift`:
`struct Circle: Shape { var body: Int { 2 } }`, `print(Circle().body)`, and
`func take(x: some Shape) -> Int { x.body }`, `print(take(x: Circle()))`.

English: `2` and `2`. Through `gikh compile b`: `1` and `1`. Mode C has
`struct ״קרײַז: ״פֿאָרעם { var body: … }` while the protocol and its default stay `גוף`, so the
default implementation wins. The file does not even import SwiftUI. Without the default it is a
compile error instead.

Fix: the per-file rules also treat a type name in `TargetFacts.declaredNames` as the program's
(the scan already does, `ModeCTargetFacts.swift` `declaredTypes`).

### 3. must-fix: P9 to P11 look only at the current file for the program's own declarations

`Sources/GikhCore/ModeCBuiltins.swift:156` (subscript label), `:166` (tuple label), `:145`
(attribute). The plan says "unless the project declares" (P9, P11); the tests pin "the file".
With the prepass in place the other files are known for names, not for subscript labels.

- **Silent.** `Model.swift`:
  `struct Holder { var name: String; subscript<T>(keyPath kp: KeyPath<Holder, T>) -> String { "own" } }`.
  `main.swift`: `let s = h[keyPath: \.name]; print(s)`. English: `own`. Through
  `gikh compile b`: `n`. The call became the compiler's `[keyPath:]`.
- **Compile error in a correct program.** A project struct with a property `element` or
  `offset` declared in one file and read in another: `h.element + h.offset` becomes
  `האַ.element + האַ.offset` in Mode C (`p1/c/Use.swift`), and the struct declares `עלעמענט`.
  These are common property names.
- A project property wrapper named with the Yiddish of `escaping` or `Sendable` in another file
  is written `@escaping`.

Fix: `tuple-label` and `attribute` also consult `declaredNames`; `builtin-label` needs the
labels of the target's subscripts in the facts (a new line kind, so a lock change to the facts
format) or, smaller, a skip when any file declares a subscript at all (one `declared` marker).
Tasks 0128 and 0129 state the criterion as "the program's own"; it holds only within one file.

### 4. should-fix: a memberwise label is rewritten when the call is to an `init` in an extension

`Sources/GikhCore/ModeCRequirements.swift:496`; the implementer's second doubt.
`struct Recipe: Identifiable { var id: Int; var name: String }` with
`extension Recipe { init(id: Double) { … } }` and `Recipe(id: 1.5)`: Mode C has
`init(אײַדי: ״טאָפּל)` and the call `״רעצעפּט(id: 1.5)` (`p1/c/Model.swift`), which does not
compile. Keeping the memberwise initializer by putting custom ones in an extension is a usual
idiom. I found no silent case; it is a compile error. Fix: leave a call whose labels are the
signature of an own `init` (`own-member init` is already in the facts), or rewrite only when the
labels are stored properties of the type.

### 5. should-fix: English attributes outside dictionary 5 are in Mode C without a report row

`@autoclosure` and `@unknown` stay English in Mode B (A→B has no word) and so in Mode C, with no
row; `@discardableResult` becomes `@discardable־רעזולטאַט`, which does not compile
(`p1/b/Use.gikh`, `p1/c/Use.swift`). The implementer says so (report §5) and task 0127 names the
three. Until the words are merged, W09x.10 counts fewer English tokens than Mode C holds, and
Mode B is not all Yiddish. Not a defect of the report code.

### 6. notes

- **Shorthand `if let X`** of a renamed property stays `if let אײַדי` and does not compile
  (the implementer's list). A compile error; a task when an app needs it.
- **Tuple labels switched off by dictionary 2** (the implementer's fourth doubt): real, and
  silent in the sense that a later selection turns the rule off and the app stops compiling.
  A test over the real data that `offset` and `element` are still free would catch it.
- **A prepass error names only the first bad file**, and no file is converted until it is
  fixed; before, each file reported its own.
- **`declaredNames` is broad for the variadic rule:** a method `דרוקן` on any type of the
  target leaves every unqualified `דרוקן(…)` Yiddish, which then does not compile where that
  method is not in scope. That is D-0080's choice (never silent); the remedy `״גיך.דרוקן` works.
- **Not from this diff, seen in a probe:** a type that lists `Hashable` and writes its own
  `hash(into:)` keeps `האַש(אַרײַן:)` in Mode C because the manifest has no such requirement
  entry; the compiler would then synthesize the conformance and ignore the method. In my probe
  the file failed to compile for other reasons (`Hasher` is not selected), so this is unconfirmed
  as a silent case. W09x.12 is meant to catch it.
- **`ParsableCommand` is not a type entry** in the manifest; its requirements are reached only
  through `AsyncParsableCommand`'s `parents:`. A direct conformer has no Yiddish name to list.
  A selection matter.

## Cleanup

Deleted `.build` and `.swiftpm` in the workspace and the built probe trees in scratch.
`du -sh`: workspace 22M, scratch 104K. No command was refused. No spurious build failure.

## Verdict

Tasks 0120 and 0124 meet their criteria and the implementer's claims are accurate, its doubts
included. Findings 1 to 3 are silent changes of meaning in what P7 d, P7 a and P9 added and must
be fixed, tests first, before any app is converted for good; they do not require undoing the
merge.

VERDICT: AGREES WITH FOLLOW-UPS
