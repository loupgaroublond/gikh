# Task 0183 — evaluation of the English-labelled twin (D-0138 point 2)

Lane: one evaluator, scratch prototype, no workspace source changed. All numbers below were measured in
this run with the head's sources (`c5959250`) and a prototype built from them, except the column for the
refusal rule of D-0133 + D-0137, which is taken from the earlier reports as the brief says.

## 0. Summary

- The twin, as the brief words it, makes **every** program of the five reports that is silent at the head
  because of this rule right (a1, a2, a4, a5, n6, s3, q01, q03, q07, q10, q11, h13, h20, m5 with a Gikh
  library; and nine of review 29's ten), refuses nothing, needs no target fact, is the same with
  `--no-target-facts`, leaves the five apps' Mode C, maps and fallback reports byte-identical, and makes
  **no locked test fail** (the full run: 1115 tests, only the 21 red-by-design ones of `T0157_*`/`T0158_*`).
- It is **not** free of silent cases. One class is left, and it is by construction: a call in a form rule B
  does NOT recognise (implicit `.init(…)`, `T.self.init`, `(T)(…)`, a metatype value), where the English
  picks the framework's VARIADIC initializer although an own initializer with the same labels is applicable
  but ranked lower. The variadic initializer has no Yiddish-labelled wrapper, so the Yiddish-labelled call
  finds only the own one. Programs: **h01** (review 29; silent under the refusal rule too), and three of
  mine: **x16**, **x18**, **x21**. At the head these four are loud (the rejected label), under the refusal
  rule x16, x18, x21 are loud (the declaration is refused) and h01 is silent.
- A small addition, "E1" (§5), writes an implicit `.init(…)` with English labels when the program has an own
  initializer with one of the labels. Measured: h01, x16, x18 become right; x21 stays silent in its three
  forms that syntax cannot type (`T.self.init`, `(T)(…)`, metatype value); two valid programs become loud
  (q04, x19: an own type whose initializer is in its BODY, called by implicit `.init`).
- Recommendation (§7): the twin replaces D-0133/D-0137. Whether with E1 or with the class above written down
  as a limit is the orchestrator's choice; my recommendation is the twin with E1 restricted as in §5.

## 1. What was built

Scratch copy of the workspace's sources, `swift build`; the diff is `evidence/W08/0183-prototype.diff`
(206 lines added, 55 removed in `Sources/GikhCore`: `ModeCFallbackContexts.swift` 668 → 733 lines including
E1's 28, `ModeCWriter.swift` +75, `CToB.swift` +14). Removed: `ownVariadicInitializers` (the label
rewriting of D-0126/D-0131), `implicitInitializer` with `entriesWithOwnInitializer` and the label
`gikh_writeTheTypeNameBeforeInit_task0163`. Rule B's call forms are untouched.

The rule: for every `init` declared directly in an `extension` (inside `#if` too), with a body, ANY of whose
first names is a Yiddish label of ANY variadic initializer entry (one table Yiddish → English over all
entries, the first entry wins) and differs from its English: after the closing brace of the declaration, on
the same line, `; ` and the twin. The twin is the declaration's own Mode C tokens from its first token
(attributes and modifiers included) up to the body, with line ends and comments replaced by one space, the
entry labels in English, and the body `{ [try] [await] self.init(<Yiddish labels>: <names>) }`.

Mode C of n1 (`evidence/W08/0183-probes/n1-mode-c-twin.swift.txt`):

    extension ״מאָדעל־קאָנפֿיגוראַציע {
        init(איז־געשפּײַכלערט־אין־זכּרון־בלויז: ״בול) {
            …
        }; init(isStoredInMemoryOnly איז־געשפּײַכלערט־אין־זכּרון־בלויז: ״בול) { self.init(איז־געשפּײַכלערט־אין־זכּרון־בלויז: איז־געשפּײַכלערט־אין־זכּרון־בלויז) }
    }

### Choices made while prototyping (none is settled by a decision)

1. **Where the twin stands:** right after the declaration's `}`, same line, separated by `; ` (two
   declarations on one line need the `;`). No line is added, so `#sourceLocation` and the map's lines stay
   right (x16: a five-line signature with comments; Mode C has exactly one line more than Mode B, the header).
2. **Source map and C→B:** the twin is ONE inserted map entry (empty `gikhText`, kind `fallback`, class
   `variadic`), and C→B removes an inserted `fallback` entry that spans several tokens together with the
   `; ` before it (14 lines in `CToB.swift`). `gikh verify` (which runs B→C→B) reports "no problems" on the
   Mode B of n1, h01, x04, x14, x15, x16; the locked `cToBGivesBackTheModeBText` passes.
3. **Fallback report:** one `variadic` row per twin, at the position after the `}`, `english` = the whole
   twin text, `yiddish` empty. Not pretty; an implementer may prefer one row per English label. The five apps
   have no such initializer: their reports are byte-identical.
4. **Parameters:** `inout` → `&x`; `@autoclosure` → `x()` (with `try`/`await` when the closure type has
   them; read from the Mode C text of the attribute name, because the attribute word is Yiddish in Mode B);
   `@escaping`, default values, `where` clause, generics, `?`/`!`, `throws`/`rethrows`/`async`, access
   level, attributes (`@MainActor`, `@inline(__always)`), `nonisolated`, `convenience`: copied as written;
   a parameter pack → `repeat each x` (not probed); one name only (`פֿאַר: T`) → `for פֿאַר: T`; `_ x` →
   forwarded without label; an unnamed `_` or `l _` → the twin names it `gikh_p<index>`. All of these run
   right in x14 and x15.
5. **An own VARIADIC parameter** cannot be forwarded. The prototype writes
   `#error("gikh: this initializer has a variadic parameter and an argument label of a variadic initializer
   of the library; …")` in the twin's place (x04: loud at the declaration's line, where the head is RIGHT).
   Better for the implementation, not prototyped: for such a declaration only, keep the head's rewriting
   (the declaration itself gets the English labels, no twin); x04 at the head shows that this is right in
   the recognised call forms, and an unrecognised form then fails to compile (loud).
6. **A twin whose English labels equal the Yiddish ones:** not written (the comparison is `sameScalars`).
7. **A collision** with a declaration the program wrote (x08, hand-written Mode B with a Latin label
   `isStoredInMemoryOnly` beside the Yiddish one): the compiler says `invalid redeclaration` (loud). Cannot
   come out of A→B, whose labels are all Yiddish.
8. **Insertions other rules make inside the signature** (`plan.before`) are not copied into the twin; none
   occurs in an extension initializer without `override` today.
9. **`required`, `override`:** cannot stand in an extension; not handled. An initializer in an actor's or a
   class's extension delegates already, so the forwarding body is legal (x15, x17).
10. **`gikh scan`:** untouched (it reads English sources). **Target facts:** untouched; the prototype reads
    none for the twin, so `--no-target-facts` changes nothing (p7, n2, a2, c1, s3, pe4, pe10, pe11, x13 rerun
    with it: all right, same prints).

## 2. How it was run

Harness: `evidence/W08/0183-probes/probe.sh.txt` (review 29's, unchanged but for keeping the English binary),
`mprobe.sh.txt` (two modules, from report 0171), `run.sh.txt`, `classify.py.txt`. Logs:
`0183-probes/results-head.log`, `results-twin.log`, `results-twin-e1.log`. 83 programs of the five reports
(n 11, p 8, a 5, c 1, m 5, pe 12, q 10, r 4, s 3, h 20, f 3, t01) and 20 of mine (x01–x07, x09–x21, sources
and the twin's Mode C under `0183-probes/x*/`), plus x08 by hand. Each: A→B, B→C, both compiled and run.
The m programs run twice (the other module as Gikh and as English), so the table has 108 rows.

Five apps: `gikh to-hybrid Examples/<app>/Sources -o … --fallback-report …` with the head tool and the
prototype, `diff -r` of the output directories (Mode C and `.gikhmap`) and `cmp` of the reports: identical
for charts (36 rows), cli (33), swiftdata (76), swiftui (44), viewer (25).

## 3. The table

"right" = Mode C prints what the English prints; "loud" = B→C error, compile error or crash; "SILENT" = both
run and print differently. The last column is the head tool on the same program. E1 is noted only where it
differs from the plain twin.

| probe | program | English prints | Mode C under the twin | twin | head |
|---|---|---|---|---|---|
| a1 | alias in the same file: T(l:), Alias(l:), T.init(l:), Self(l:) in the alias extension | `1 own 2 own 3 own 4 own done` | `1 own 2 own 3 own 4 own done` | right | SILENT: 1 2 own 3 4 own done |
| a2 | alias, extension and calls in three files | `1 own 2 own done` | `1 own 2 own done` | right | SILENT: 1 2 own done |
| a3 | alias in the same file, implicit .init(l:) | `1 own 2 own done` | `1 own 2 own done` | right | loud: compile error main.gikh:5: incorrect argument label in call (have 'gik |
| a4 | alias of an alias, the first module-qualified | `1 own 2 own done` | `1 own 2 own done` | right | SILENT: 1 2 own done |
| a5 | alias nested in an own type: extension Box.Setup | `1 own 2 own done` | `1 own 2 own done` | right | SILENT: 1 2 own done |
| c1 | implicit .init(l:), own initializer in another file (p7) | `1 own done` | `1 own done` | right | loud: compile error main.gikh:5: incorrect argument label in call (have 'gik |
| f1 | private alias of T in one file, a private own struct of the same name in another | `3 true` | compile error Alias.gikh:5: value of type 'Setup' (aka 'ModelConfiguration') has no member 'איז־געשפּײַכלערט־אין־זכּרו | loud | loud: compile error Alias.gikh:5: value of type 'Setup' (aka 'ModelConfigura |
| f2 | private protocol T conforms to in one file, another private protocol of the same name in another | `0 true` | compile error Conf.gikh:7: value of type '״מאָדעל־קאָנפֿיגוראַציע' (aka 'ModelConfiguration') has no member 'איז־געשפ | loud | loud: compile error Conf.gikh:7: value of type '״מאָדעל־קאָנפֿיגוראַציע' (ak |
| f3 | own struct Schema-like: an own type nested in an own enum named like an alias path elsewhere? control: own protocol, onl | `0 0` | compile error main.gikh:9: type '״סכעמע' (aka 'Schema') has no member '״ווערסיע' | loud | loud: compile error main.gikh:9: type '״סכעמע' (aka 'Schema') has no member  |
| h01 | extension of a LIBRARY protocol, where Self == T | `1 2 3 done` | `1 2 3 own done` | SILENT / E1: right | loud: compile error main.gikh:16: incorrect argument label in call (have 'gi |
| h02 | extension of a library protocol constrained to an own protocol T conforms to | `1 own 2 own 3 own done` | `1 own 2 own 3 own done` | right | loud: compile error main.gikh:18: incorrect argument label in call (have 'gi |
| h03 | conformance written on a protocol ALIAS | `1 own 2 own 3 own done` | `1 own 2 own 3 own done` | right | loud: compile error main.gikh:19: incorrect argument label in call (have 'gi |
| h04 | conformance through a protocol COMPOSITION alias | `1 own 2 own 3 own done` | `1 own 2 own 3 own done` | right | loud: compile error main.gikh:20: incorrect argument label in call (have 'gi |
| h05 | nested protocols, inheritance written unqualified inside the namespace | `1 own 2 own 3 own done` | `1 own 2 own 3 own done` | right | loud: compile error main.gikh:21: incorrect argument label in call (have 'gi |
| h06 | extension through an alias in a generic own type | `-` | (English does not compile) | n/a | n/a |
| h07 | extension through an alias inherited from a superclass | `1 own 2 own 3 own done` | `1 own 2 own 3 own done` | right | loud: compile error main.gikh:18: incorrect argument label in call (have 'gi |
| h08 | extension through an alias declared in a protocol extension | `-` | (English does not compile) | n/a | n/a |
| h09 | extension through an INFERRED associated type | `-` | (English does not compile) | n/a | n/a |
| h10 | alias written with parentheses | `1 own 2 own 3 own done` | `1 own 2 own 3 own done` | right | loud: compile error main.gikh:17: incorrect argument label in call (have 'gi |
| h11 | generic alias | `1 own 2 own 3 own done` | `1 own 2 own 3 own done` | right | loud: compile error main.gikh:17: incorrect argument label in call (have 'gi |
| h12 | alias and conformance inside #if | `1 own 2 own 3 own done` | `1 own 2 own 3 own done` | right | loud: compile error main.gikh:21: incorrect argument label in call (have 'gi |
| h13 | own nested type named like the library type; module-qualified call | `1 own 2 own done` | `1 own 2 own done` | right | SILENT: 1 2 own done |
| h14 | extension of Optional where Wrapped == T, implicit .init | `1 own 2 own 3 own done` | compile error main.gikh:5: cannot find type '״אײַנגעוויקלט' in scope | loud | loud: compile error main.gikh:5: cannot find type '״אײַנגעוויקלט' in scope |
| h15 | own protocol requirement with the variadic shape; Self.init in a protocol extension | `1 done` | compile error main.gikh:7: initializer 'init(for:isStoredInMemoryOnly:)' has different argument labels from those req | loud | loud: compile error main.gikh:7: initializer 'init(for:isStoredInMemoryOnly: |
| h16 | static factory named like the type | `1 own 2 done` | compile error main.gikh:15: extra argument 'פֿאַר' in call | loud | loud: compile error main.gikh:15: extra argument 'פֿאַר' in call |
| h17 | subclass of ModelContainer (is it final?) | `-` | (English does not compile) | n/a | n/a |
| h18 | generic parameter named like the library type | `1 own done` | `1 own done` | right | right |
| h19 | protocol extension of an own protocol; conformance stated on an own protocol that inherits a nested-qualified one | `1 own 2 own 3 own done` | `1 own 2 own 3 own done` | right | loud: compile error main.gikh:18: incorrect argument label in call (have 'gi |
| h20 | own type named like the library type in a FUNCTION body; module-qualified call | `1 own 2 own done` | `1 own 2 own done` | right | SILENT: 1 2 own done |
| m1 (lib=gikh) | two modules: Lib declares public init(isStoredInMemoryOnly: Bool) on ModelConfiguration; the English App is ambiguous (d | `-` | (English does not compile) | n/a | n/a |
| m1 (lib=english) | two modules: Lib declares public init(isStoredInMemoryOnly: Bool) on ModelConfiguration; the English App is ambiguous (d | `-` | (English does not compile) | n/a | n/a |
| m2 (lib=gikh) | two modules: Lib declares init(isStoredInMemoryOnly: Int) | `1 own 2 own 3 own done` | `1 own 2 own 3 own done` | right | loud: compile error main.gikh:10: no exact matches in call to initializer |
| m2 (lib=english) | two modules: Lib declares init(isStoredInMemoryOnly: Int) | `1 own 2 own 3 own done` | compile error main.gikh:10: no exact matches in call to initializer | loud | loud: compile error main.gikh:10: no exact matches in call to initializer |
| m3 (lib=gikh) | two modules: Lib declares init(schema: Schema) (a label of no variadic entry) | `1 own 2 own 3 own done` | `1 own 2 own 3 own done` | right | right |
| m3 (lib=english) | two modules: Lib declares init(schema: Schema) (a label of no variadic entry) | `1 own 2 own 3 own done` | `1 2 3 done` | SILENT | SILENT: 1 2 3 done |
| m4 (lib=gikh) | two modules: ModelContainer with a migration plan (types the library lacks; no result) | `1 own 2 own 3 own done` | compile error : emit-module command failed with exit code 1 (use -v to see invocation) | loud | loud: compile error : emit-module command failed with exit code 1 (use -v to |
| m4 (lib=english) | two modules: ModelContainer with a migration plan (types the library lacks; no result) | `1 own 2 own 3 own done` | compile error main.gikh:5: cannot find type '״סכעמע־מיגראַציע־פּלאַן' in scope | loud | loud: compile error main.gikh:5: cannot find type '״סכעמע־מיגראַציע־פּלאַן'  |
| m5 (lib=gikh) | two modules: Lib declares init(_ name: String, isStoredInMemoryOnly: Bool); T(…), T.init(…), implicit .init(…) | `1 own 2 own 3 own done` | `1 own 2 own 3 own done` | right | SILENT: 1 own 2 own 3 done |
| m5 (lib=english) | two modules: Lib declares init(_ name: String, isStoredInMemoryOnly: Bool); T(…), T.init(…), implicit .init(…) | `1 own 2 own 3 own done` | `1 own 2 own 3 done` | SILENT | SILENT: 1 own 2 own 3 done |
| n0 | control: no own initializer | `1 done` | `1 done` | right | right |
| n1 | own init(isStoredInMemoryOnly:) in extension T, bare call | `1 own done` | `1 own done` | right | right |
| n2 | the same, extension in another file | `1 own done` | `1 own done` | right | right |
| n3 | own init(named:isStoredInMemoryOnly:) | `1 own 2 done` | `1 own 2 done` | right | right |
| n4 | own on a second type | `1 own 2 done` | `1 own 2 done` | right | right |
| n5 | initializer in a protocol extension | `1 done` | `1 done` | right | right |
| n6 | extension on an own typealias | `1 own 2 own done` | `1 own 2 own done` | right | SILENT: 1 2 own done |
| n7 | own with one more defaulted parameter, same type | `1 done` | `1 done` | right | right |
| n8 | (English does not compile) | `-` | (English does not compile) | n/a | n/a |
| n10 | control | `1 2 cache done` | `1 2 cache done` | right | right |
| n11 | control | `1 2 cache done` | `1 2 cache done` | right | right |
| p1 | T.init(l: …), own initializer in an extension of T | `1 own done` | `1 own done` | right | right |
| p2 | implicit .init(l: …) with the type from the context, own initializer in the same file | `1 own done` | `1 own done` | right | loud: compile error main.gikh:5: incorrect argument label in call (have 'gik |
| p3 | Self(l: …) and self.init(l: …) inside an extension of T | `1 own 2 own done` | `1 own 2 own done` | right | right |
| p4 | the own initializer in a module-qualified extension (extension SwiftData.ModelConfiguration) | `1 own done` | `1 own done` | right | right |
| p5 | the reference T.init(l:), stored and passed to map | `1 own 2 own done` | `1 own 2 own done` | right | right |
| p6 | M.T(l: …), M.T.init(l: …), Self.init(l: …) | `1 own 2 own 3 4 own done` | `1 own 2 own 3 4 own done` | right | right |
| p7 | implicit .init(l: …), own initializer in ANOTHER file of the target | `1 own done` | `1 own done` | right | loud: compile error main.gikh:5: incorrect argument label in call (have 'gik |
| p8 | control: implicit .init(l: …) in a program with no own initializer | `1 2 done` | `1 2 done` | right | right |
| pe1 | protocol extension init(isStoredInMemoryOnly: Int) (another parameter type), the library type conforms; T(l:), T.init(l: | `1 own 2 own 3 own 4 done` | `1 own 2 own 3 own 4 done` | right | loud: compile error main.gikh:13: integer literal value '1' cannot be used a |
| pe2 | protocol extension init(for: Item.Type) beside the framework's variadic init(for:...); T(for:), T.init(for:), .init(for: | `1 own 2 own 3 own 4 own done` | `1 own 2 own 3 own 4 own done` | right | loud: compile error main.gikh:18: incorrect argument label in call (have 'gi |
| pe3 | protocol extension init(for: Item.Type, note: String = "") and a constrained extension where Self == ModelConfiguration | `1 done` | `1 done` | right | right |
| pe4 | pe2 with the protocol and its extension in Proto.swift, the conformance in Conf.swift, the calls in main.swift | `1 own 2 own 3 own done` | `1 own 2 own 3 own done` | right | loud: compile error main.gikh:10: incorrect argument label in call (have 'gi |
| pe5 | the conformance through an own protocol that inherits: protocol Stored: MemoryMakeable; extension ModelConfiguration: St | `1 own 2 own 3 own done` | `1 own 2 own 3 own done` | right | loud: compile error main.gikh:19: incorrect argument label in call (have 'gi |
| pe6 | protocol extension init(named:) (no entry label), the library type conforms; the framework call beside it | `1 own 2 3 own done` | `1 own 2 3 own done` | right | right |
| pe7 | protocol extension init(for:) with an entry label, only an OWN struct conforms (no library type); the framework call bes | `1 own 2 own 3 done` | `1 own 2 own 3 done` | right | loud: compile error main.gikh:16: incorrect argument label in call (have 'gi |
| pe8 | constrained extension where Self: Tagged (the library type conforms to both protocols): init(for: Item.Type) | `1 own 2 own 3 own done` | `1 own 2 own 3 own done` | right | loud: compile error main.gikh:19: incorrect argument label in call (have 'gi |
| pe9 | the conformance extension written on an alias: typealias Setup = ModelConfiguration; extension Setup: MemoryMakeable | `1 own 2 own 3 own done` | `1 own 2 own 3 own done` | right | loud: compile error main.gikh:19: incorrect argument label in call (have 'gi |
| pe10 | pe5 across files: the inheriting protocol and the conformance in Conf.swift, the protocol and its extension in Proto.swi | `1 own 2 own 3 own done` | `1 own 2 own 3 own done` | right | loud: compile error main.gikh:10: incorrect argument label in call (have 'gi |
| pe11 | the alias in Alias.swift, the conformance on the alias in Conf.swift, the protocol extension in Proto.swift | `1 own 2 own 3 own done` | `1 own 2 own 3 own done` | right | loud: compile error main.gikh:10: incorrect argument label in call (have 'gi |
| pe12 | a where Self == Box constrained extension with init(for:); Box is an own struct; the library type conforms to the protoc | `1 own 2 done` | `1 own 2 done` | right | right |
| q01 | T.self.init(l: …), own initializer in an extension of T | `1 own done` | `1 own done` | right | SILENT: 1 done |
| q03 | (T)(l: …) parenthesised and T?.some(T(l:…)) and [T(l:…)] | `1 own 2 own 1 done` | `1 own 2 own 1 done` | right | SILENT: 1 2 own 1 done |
| q04 | false refusal: an own type with init(for:) and an implicit .init(for:), no SwiftData at all | `3 2` | `3 2` | right / E1: loud compile error main.gikh:9: incorrect argument label in call  | loud: compile error main.gikh:9: incorrect argument label in call (have 'gik |
| q05 | own initializer with a trailing closure and one with a default argument | `1 own closure closure 2 own int 3 done` | `1 own closure closure 2 own int 3 done` | right | loud: compile error main.gikh:5: incorrect argument label in call (have 'isS |
| q07 | own initializer with the entry's labels plus one more, defaulted, of a more specific type | `1 own done` | `1 own done` | right | SILENT: 1 done |
| q09 | implicit .init(l:…) where the own initializer is on an OWN type and the context is the library type | `1 mine done` | `1 mine done` | right | loud: compile error main.gikh:7: extra argument 'gikh_writeTheTypeNameBefore |
| q10 | a metatype value: let kind = T.self; kind.init(l: …); and a generic function over a protocol with the initializer | `1 own 2 own done` | `1 own 2 own done` | right | SILENT: 1 2 done |
| q11 | own initializer found through a protocol the program declares: T conforms, generic code calls M.init(l:) | `1 own done` | `1 own done` | right | SILENT: 1 done |
| q11b | protocol requirement init(named:) (no entry label) witnessed by an own initializer on the library type | `1 own done` | `1 own done` | right | right |
| q11c | protocol requirement init(isStoredInMemoryOnly:) and NO own initializer: the library type is declared to conform | `1 done` | `1 done` | right | right |
| r1 | RIGHT: own initializer with labels that are no entry's (named:), beside the framework's call | `1 own 2 done` | `1 own 2 done` | right | right |
| r2 | RIGHT: own init(for:) on a library type WITHOUT a variadic entry (Date), and on an own type in an extension | `1 own 5 4 3 done` | `1 own 5 4 3 done` | right | loud: compile error main.gikh:7: extra argument 'gikh_writeTheTypeNameBefore |
| r3 | own initializer with one entry label and one REQUIRED label of its own (name:for:) on ModelContainer | `1 own x 2 done` | `1 own x 2 done` | right | right |
| r4 | RIGHT: own unlabelled initializer and a static factory on ModelContainer; variadic call forms T.init / SwiftData.T / Sel | `1 own 2 factory 3 4 done` | 1 own then a run-time crash (NSUnknownKeyException, 0172 report §7; not this rule) | loud (crash) | loud (crash) |
| s1 | module-qualified extension SwiftData.ModelConfiguration | `1 own done` | `1 own done` | right | right |
| s2 | extension inside #if, and the initializer inside #if in the extension | `1 own done` | `1 own done` | right | right |
| s3 | alias nested in an own type declared in ANOTHER file; extension Box.Setup | `1 own done` | `1 own done` | right | SILENT: 1 done |
| t01 | a Foundation-only program observes the type of CGPoint.x | `Double true` | `CGFloat false` | SILENT | SILENT: CGFloat false |
| x01 | own GENERIC init<T>(for: T) on T against the framework's variadic; T(…), T.init(…), implicit .init, T.self.init, metatyp | `1 own 2 own 3 own 4 own 5 own 6 own done` | `1 own 2 own 3 own 4 own 5 own 6 own done` | right | loud: compile error main.gikh:11: incorrect argument label in call (have 'gi |
| x02 | own init(for: Any) against the framework's variadic; five call forms | `1 own 2 own 3 own 4 own 5 own done` | `1 own 2 own 3 own 4 own 5 own done` | right | loud: compile error main.gikh:11: incorrect argument label in call (have 'gi |
| x03 | own init(for: any PersistentModel.Type) (the variadic's element type); own body calls the framework's variadic with two  | `1 own 2 own 3 own 4 own 5 own 6 done` | `1 own 2 own 3 own 4 own 5 own 6 done` | right | loud: compile error main.gikh:11: incorrect argument label in call (have 'gi |
| x04 | own VARIADIC init(for: Item.Type..., note: String = "") (cannot be forwarded) | `1 own 2 2 own 1 done` | compile error main.gikh:7: gikh: this initializer has a variadic parameter and an argument label of a variadic initia | loud | right |
| x05 | own init(for: Other.Type) not applicable to the call; the English picks the framework's variadic in forms rule B does no | `1 2 3 4 5 own done` | compile error main.gikh:10: cannot convert value of type '״זאַך.Type' to expected argument type 'Other.Type' | loud / E1: loud compile error main.gikh:11: cannot convert value of type '״ז | loud: compile error main.gikh:10: extra argument 'gikh_writeTheTypeNameBefor |
| x06 | protocol requirement init(isStoredInMemoryOnly: Bool) witnessed by the framework's; own init(isStoredInMemoryOnly: Int)  | `1 2 own 3 4 own 5 done` | `1 2 own 3 4 own 5 done` | right | loud: compile error main.gikh:15: incorrect argument label in call (have 'gi |
| x07 | own struct Box, no library type, no SwiftData: extension init(for:) with every call form | `box 1 box 2 box 3 box 4 box 5 box 6 box 7 [6, 7] box 8 box 9 box 10 box 22 box 12 box 13 done` | `box 1 box 2 box 3 box 4 box 5 box 6 box 7 [6, 7] box 8 box 9 box 10 box 22 box 12 box 13 done` | right | loud: compile error main.gikh:13: no exact matches in call to initializer |
| x09 | protocol extension init(for:) and a conforming own type that declares init(for:) itself; a library type conforms too | `1 Box 2 P 3 P 4 P 5 P 6 done` | `1 Box 2 P 3 P 4 P 5 P 6 done` | right | loud: compile error main.gikh:13: cannot convert value of type 'Int' to expe |
| x10 | constrained extensions: Optional<T>, Array where Element == T, an own generic type where T == Int | `1 wrap 2 wrap 3 opt 4 opt 5 arr 6 arr 1 done` | `1 wrap 2 wrap 3 opt 4 opt 5 arr 6 arr 1 done` | right | loud: compile error main.gikh:11: incorrect argument label in call (have 'gi |
| x11 | failable, throwing and async own initializers with entry labels | `1 own? true 2 own throws caught 3 4 own? true 5 own! 6 done` | `1 own? true 2 own throws caught 3 4 own? true 5 own! 6 done` | right | loud: compile error main.gikh:17: extraneous argument label 'gikh_writeTheTy |
| x12 | @Model class with an initializer in its extension and one in its body, both with an entry label | `ext 1 ext 2 ext 3 104 ext [5] done` | `ext 1 ext 2 ext 3 104 ext [5] done` | right | loud: compile error main.gikh:8: incorrect argument label in call (have 'gik |
| x13 | two extensions of T in two other files, each with an own initializer; calls in main | `1 ownA 2 ownB ownA 3 ownA 4 ownB ownA 5 done` | `1 ownA 2 ownB ownA 3 ownA 4 ownB ownA 5 done` | right | loud: compile error ExtB.gikh:3: cannot convert value of type '״זאַך.Type' t |
| x14 | parameters: inout, @autoclosure, @escaping with a default, _ with a default, unnamed _, one name only, on an own type an | `box 24 box 27 box 26 own 5 true 3 5 own 6 true 6 7 own 7 false 3 5 7 done` | `box 24 box 27 box 26 own 5 true 3 5 own 6 true 6 7 own 7 false 3 5 7 done` | right | loud: compile error main.gikh:22: cannot convert value of type 'Int' to expe |
| x15 | attributes and isolation: @MainActor, @available, nonisolated, public, an actor's extension, a class with a subclass, an | `actor base base enum enum main plain nonisolated own own done` | `actor base base enum enum main plain nonisolated own own done` | right | loud: compile error main.gikh:17: incorrect argument label in call (have 'gi |
| x16 | a signature over several lines with comments; #line after it; a generic own with a where clause; Optional parameter (ran | `16 1 own seq 2 3 4 own seq 5 own opt done` | `16 1 own seq 2 3 own opt 4 own seq 5 own opt done` | SILENT / E1: right | loud: compile error main.gikh:23: incorrect argument label in call (have 'gi |
| x17 | ModelContainer: own convenience init(for: Item.Type) throws beside the framework's variadic throws; Schema: own init(_:v | `1 own 2 own 3 own2 own 4 5 own done` | `1 own 2 own 3 own2 own 4 5 own done` | right | loud: compile error main.gikh:12: incorrect argument label in call (have 'gi |
| x18 | protocol with a requirement init(for:) AND a default in its extension; the library type conforms; direct, generic and im | `1 2 default 3 4 default done` | `1 2 default 3 default 4 default done` | SILENT / E1: right | loud: compile error main.gikh:12: incorrect argument label in call (have 'gi |
| x19 | own type with init(for:) in its BODY called by implicit .init, in a program that also has an extension initializer with  | `1 box 2 own 3 own 4 own 5 own done` | `1 box 2 own 3 own 4 own 5 own done` | right / E1: loud compile error main.gikh:7: incorrect argument label in call  | loud: compile error main.gikh:7: incorrect argument label in call (have 'gik |
| x20 | own with an entry label and one more defaulted label of its own, Optional parameter; implicit .init | `1 own 2 own 3 own done` | `1 own 2 own 3 own done` | right | SILENT: 1 2 own 3 own done |
| x21 | x16's lower-ranked own (two owns, one Optional) reached through T.self.init, (T)(…), a metatype value and a generic func | `1 2 3 4 5 done` | `1 2 own opt 3 own opt 4 own opt 5 own opt done` | SILENT / E1: SILENT 1 2 own opt 3 own opt 4 own opt 5 done | loud: compile error main.gikh:10: incorrect argument label in call (have 'פֿ |

### The silent rows under the twin, each explained from the Mode C text

- **h01** (`extension Hashable where Self == ModelConfiguration { init(for kind: Item.Type) }`). Calls 1 and 2
  (`T(for:)`, `T.init(for:)`) are written `for:` and choose between the framework's variadic and the twin
  as the English does (the framework's, a member of the type, beats the protocol extension's): right. Call 3
  is `let צע: ״מאָדעל־קאָנפֿיגוראַציע = .init(פֿאַר: ״זאַך.self)`: rule B does not recognise an implicit
  `.init`, the label stays Yiddish, the only candidate is the program's `init(פֿאַר:)`; the English reaches
  the framework's. Silent under the refusal rule too (review 29), loud at the head.
- **x18** (own protocol with the requirement and a default `where Self == T`): the same at its call 3.
- **x16** (two own initializers on `T`: a generic `init<S: Sequence>(for:isStoredInMemoryOnly: = true)` and
  `init(for kind: Item.Type?)`): the English picks the framework's variadic for `T(for: Item.self)` and for
  the implicit `.init(for: Item.self)`. The bare call is right (English labels, same candidates). The
  implicit one keeps `פֿאַר:` and reaches `init(פֿאַר: ״זאַך.Type?)`: `own opt`.
- **x21** (the same two initializers; `T.self.init`, `(T)(…)`, a metatype value, implicit `.init` on `T?`):
  silent in all four, for the same reason.
- **m5 with the other module in English** (`.init(_:isStoredInMemoryOnly:)` declared by an English module):
  as at the head; the documented limit of D-0133 point 6 (an English module has no twin). With the other
  module as Gikh, its Mode C carries the twin and all three forms are right (silent at the head).
- **m3 (English module)** and **t01**: not this rule (no variadic label; `CGFloat`), unchanged from the head.

What makes the class: (i) a call form rule B does not recognise, (ii) the framework's VARIADIC initializer
is what the English picks, (iii) an own initializer with the call's labels is applicable all the same. With
(iii) false the Mode C does not compile (x05: loud, as at the head for any implicit `.init` of a variadic
initializer). With a non-variadic framework initializer there is a Yiddish wrapper and the ranking is the
English one (x06 calls 4 and 5: right). An own non-variadic initializer in an extension of the type itself
normally BEATS the variadic one (x01 generic, x02 `Any`, x03 the existential, x13, x17, x19, x20: the English
prints `own` in every form, and so does Mode C); the own one loses only in corners: a protocol extension
(h01, x18) and whatever made the solver prefer the variadic in x16/x21 (I did not find out why x16 differs
from x19; it is the compiler's ranking, which is the point of not predicting it).

### Loud rows under the twin

x04 (own variadic, choice 5: the one program that is right at the head and loud under the twin); x05
(nothing applicable: correct to be loud); r4 (run-time crash at the head too, report 0172 §7); h14, h15,
h16, f1, f2, f3, m2 with an English library, m4: missing library names or shapes outside this rule,
identical to the head.

## 4. My programs (x series), what each was for

| probe | aimed at | result |
|---|---|---|
| x01, x02, x03 | own generic / `Any` / existential against the variadic, five call forms | right; the English prefers the own non-variadic one |
| x04 | own variadic with a default beside it | loud (`#error`), head right |
| x05 | unrecognised forms, own not applicable | loud (compile error), as head |
| x06 | requirement witnessed by the framework's; own with another type; generic call | right |
| x07 | `struct Box` with `extension Box { init(for:) }`, no library, 13 call forms (bare, `.init`, implicit, `Box.self.init`, metatype, reference in `map`, `Self(…)`, `Self.init`, generic through a protocol, delegation, a stored reference, `Box?`) | right (head: does not compile) |
| x08 | twin colliding with a hand-written Latin-labelled declaration | loud: `invalid redeclaration` |
| x09 | protocol extension twin, conforming own type declares the same initializer itself, library type conforms too | right |
| x10 | constrained extensions: `Optional<T>`, `Array where Element == T`, own generic `where T == Int` | right |
| x11 | `init?`, `init!`, `throws`, `async` | right |
| x12 | `@Model` class: initializer in its extension and one in its body with entry labels | right; the macro does not mind |
| x13 | two extensions in two files (one through an alias); also `--no-target-facts` | right both ways |
| x14 | `inout`, `@autoclosure` (also throwing, `rethrows`), `@escaping` with default, `_` with default, unnamed `_`, one name only | right |
| x15 | actor extension, class with subclass, enum, `@MainActor`, `nonisolated`, `@inline(__always)` | right |
| x16 | multi-line signature with comments, `where` clause, Optional own | **SILENT** at the implicit `.init` (E1: right) |
| x17 | `ModelContainer`: `convenience … throws`, delegation between twins, `T.self.init` | right |
| x18 | requirement plus default `where Self == T` | **SILENT** at the implicit `.init` (E1: right) |
| x19 | own body initializer called implicitly, beside an extension initializer with the label | right (E1: loud) |
| x20 | own with an entry label and a defaulted label of its own | right (head: SILENT) |
| x21 | x16's pair through `T.self.init`, `(T)(…)`, metatype, `T?` | **SILENT** in four forms (E1: three) |

Not probed: a parameter pack; `consuming`/`borrowing`/`isolated` parameters; property-wrapper or
result-builder attributes on a parameter; an initializer in an extension in another ENGLISH module beyond
m2/m5; a twin in a `#if` branch that is not compiled (s2 covers the compiled branch: right).

## 5. Variant E1 (measured, optional)

In the prototype behind the environment variable `GIKH_T0183_E1`: an implicit `.init(l1: …)` (and the
reference `.init(l1:)`), all of whose labels are labels of one variadic initializer entry, and one of whose
labels is a label of an own initializer of the file or, by the existing `ownMembers` facts, of the target,
is written with the English labels. It then chooses among the framework's initializers and the twins, as
the English does. Differences from the plain twin over the 108 rows: h01, x16, x18 right; x21's call 5 right
(calls 2–4 stay silent); q04 and x19 loud (`incorrect argument label in call (have 'for:', expected
'פֿאַר:')`): an own type whose initializer stands in the type's BODY has no twin. q04 is a program without
any library type, the kind review 28 objected to refusing. Narrower trigger, not prototyped: "a TWINNED
initializer has one of the labels" (in the file; across files it needs a target-facts line, absent unless
needed). q04 would then be right again; x19 would stay loud unless body initializers of structs and enums
get twins too. E1 does not reach `T.self.init`, `(T)(…)` (both could be added to rule B's forms: they name
the type) or a metatype value (cannot be recognised: the residual limit).

## 6. Counts

Over the 108 rows (7 of them programs whose English does not compile, left out below; r4 counted loud):

| | head | refusal rule D-0133 + D-0137 (from the reports, not rerun) | twin | twin + E1 |
|---|---|---|---|---|
| right | 27 | not counted in the reports | 82 | 83 |
| loud | 56 | every program with such an initializer where the rule sees it (by design) | 12 | 14 |
| SILENT, all causes | 18 | — | 7 | 4 |
| SILENT because of this rule, one target | 14 (a1, a2, a4, a5, n6, s3, q01, q03, q07, q10, q11, h13, h20, x20) | 10 (review 29: h01–h05, h07, h10, h11, h13, h20), plus a2/s3 with `--no-target-facts` | **4** (h01, x16, x18, x21) | **1** (x21, three forms) |
| SILENT, other module | m5 Gikh and English | m5 English | m5 English | m5 English |
| SILENT, not this rule | m3 English, t01 | the same | the same | the same |
| valid programs loud that are right in English | 43 programs are loud by the rejected label on an implicit `.init` (q04, r2, q09 and x07 among them: programs without the library types) | n3, n7, r3, pe3 and pe12 (`where` clauses), f1, f2, and every valid program with such an initializer: refused by design | x04 (own variadic) | x04, q04, x19 |
| right at the head, not right under the rule | — | n1–n4, n7, p1, p3–p6, r3, s1, s2 … (refused) | x04 | x04 |
| target-facts changes | — | two new line kinds (`library-alias`, `library-conformance`) | none | none (reads the existing `ownMembers`) |
| `--no-target-facts` | implicit refusal across files lost | cross-file alias and conformance silent | no difference | E1's cross-file trigger lost |
| code (`ModeCFallbackContexts.swift`) | 668 lines | ≈ 698 + the D-0137 collector (report 0172) | 705 (+75 writer, +14 C→B) | 733 |
| locked tests that must change | — | 3 expectations of `T0163_2`, 4 tests of `T0163_1`, 1 line of `W04Support.swift` | **none** | **none** |

Locked tests against the prototype: `swift test --filter 'T0163|T0164|T0165'`: 25 tests in 4 suites pass
(`evidence/W08/0183-locked-t0163-run.log`). The full run: 1115 tests, 21 failing, all in the seven
`T0157_*`/`T0158_*` suites (`evidence/W08/0183-full-test-run-failures.log`). Why `T0163_1` passes although it
"pins the rewriting": its expectations are `contains` checks on the declaration's line ("the line holds
`init(for א: Int, configurations ב: Int)`") and on the call, and the twin puts exactly that text on that
line beside the Yiddish declaration. They do not pin that the Yiddish-labelled declaration is GONE; a test
for the twin has to say so itself. `docs/b-to-c.md` §4.7 (line 449) describes the rejected label and has to
be rewritten.

## 7. Recommendation

**The twin replaces D-0133 and D-0137** (and D-0131 points 2 and 3). By D-0138 point 3's own wording it does
not pass strictly: it is not "right on all of them or only loud"; h01 stays silent, and I found three more
programs of the same class. I recommend it all the same, for these reasons:

1. It closes 13 of the 14 same-target silent programs of the head and 9 of the 10 that broke the refusal
   rule, with no recognition of the extended type at all; what review 29 broke (aliases, compositions,
   nesting, protocol aliases, file-private names) cannot break it, because it does not look.
2. It refuses nothing. The refusal rule's whole accepted cost (n3, n7, r3, the `where` clauses, f1, f2 and
   every valid program with such an initializer) is gone, and so are the head's refusals of implicit
   `.init` in programs that never touch the library (q04, q09, r2, x07).
3. What it leaves is one describable class, not a list of spellings: an unrecognised call form whose
   English meaning is the framework's VARIADIC initializer while a lower-ranked own initializer with the
   same labels exists. The root is that a variadic initializer has no Yiddish-labelled wrapper; no rule on
   the own declaration can change that. Three of the four programs need a protocol extension or two own
   overloads to get the own one ranked below the variadic.
4. No target fact, no locked test changed, the apps identical, about 90 lines net.

On top of it I recommend **E1 with the narrow trigger** (an implicit `.init` whose labels are all one
variadic entry's is written in English when the target has a twinned initializer with one of the labels),
and adding `T.self.init` and `(T)(…)` to rule B's forms: then of everything probed here only a metatype
VALUE with a lower-ranked own initializer stays silent (x21 call 4), to be documented as the limit, and
x19's shape is the one loud false refusal. If the orchestrator wants no further machinery: the plain twin
with the class of §3 documented as the limit; it is still strictly fewer silent programs than either
alternative (4 against 14 and 10) and no refused program but x04.

What kills nothing but must be said: x16/x18/x21 are loud under the refusal rule and at the head, and silent
under the plain twin. If "no program that is loud today may become silent" is the criterion, the plain twin
fails it on those three and E1 is needed (it repairs x16 and x18; x21's three forms need the two added call
forms and leave the metatype value).

For the own variadic parameter (x04): keep the head's in-place English labels for that declaration instead
of the prototype's `#error`.

## 8. Not done

- No held tests under `Tests/Fixtures/T0183/`, no lock-change patches (none is needed for the T0163 files;
  see §6): context ran out after the facts and the recommendation, as the brief orders them.
- The narrow E1 trigger, twins for body initializers, `T.self.init`/`(T)(…)` as rule B forms, and the
  in-place labels for an own variadic initializer are proposals, not prototyped.
- The refusal rule's column is from the reports; its prototype was not rebuilt.
- Why the solver prefers the variadic in x16 but the Optional own in x19 was not investigated.
- The fallback-report shape of a twin row (choice 3) is a placeholder.

## 9. Files

Added, all new: `evidence/W08/0183-twin-report.md` (this), `evidence/W08/0183-table.md` (the table alone),
`evidence/W08/0183-prototype.diff`, `evidence/W08/0183-locked-t0163-run.log`,
`evidence/W08/0183-full-test-run-failures.log`, `evidence/W08/0183-probes/` (harness, three result logs,
x01–x21 with sources and the twin's Mode C, two Mode C samples). Nothing else in the workspace was touched;
no permission refusal occurred; no unexplained failure occurred (nothing under `evidence/spurious/`).
Cleaning: the scratch copy's `.build` and the probes' binaries are deleted; scratch is 92 MB of sources and
logs; nothing was built in the workspace.

## 10. Handover: the follow-up of D-0139 (points a to e of the orchestrator's second message) is NOT started

The evaluation above (the first brief) is complete. The evaluator reached its context limit before the
follow-up; a successor takes it. What the successor needs:

- **Decision as given:** the plain twin (no E1); rule B additionally recognises `T.self.init(…)` and `(T)(…)`;
  an own variadic parameter keeps the `#error` in the twin's place; the silent class of §3 and m5 with an
  English module are documented limits; the rejected label, the implicit-`.init` refusal and the
  own-initializer rewriting go.
- **Prototype:** `evidence/W08/0183-prototype.diff` applies to the head's `Sources/` (`patch -p1` after
  fixing the two path prefixes in its headers). It still CONTAINS variant E1 behind the environment variable
  `GIKH_T0183_E1` (`ownInitializerLabels`, `variantE1`, `implicitInitializer`, the two calls of it in
  `visit(_: MemberAccessExprSyntax)`, `import Foundation`): delete those for D-0139 point 1.
- **Point 2, where:** `libraryType(_ expression:)` in `ModeCFallbackContexts.swift` is the one place that
  decides what names the type; `T.self` is a `MemberAccessExprSyntax` whose name is the keyword `self` on a
  base that names the type, `(T)` a `TupleExprSyntax` with one unlabelled element. q01 and q03 are the
  probes; x21 calls 2 and 3 should become right, calls 4 and 5 stay the documented limit.
- **Harness and programs:** `evidence/W08/0183-probes/` (`probe.sh.txt`, `mprobe.sh.txt`, `run.sh.txt`,
  `classify.py.txt`; x01–x21). The older series are under the five reports' probe directories. In
  `run.sh.txt` and the probe scripts `$SCRATCH` stands for the scratch root.
- **Locked tests:** with the prototype as measured, none changes (§6); to be confirmed again with points 2
  and 3 in. `W04Support.swift` needed nothing in this run.
- **Tests to write (point b):** note from §6 that the locked `T0163_1` checks are satisfied by `contains`;
  a twin test must itself assert that the Yiddish-labelled declaration is still there AND the twin follows
  on the same line, and that `gikh_writeTheTypeNameBeforeInit` is gone from `Sources/`.
- **Scratch:** the evaluator's scratch copy has no `.build` any more; nothing there is needed that is not
  in `evidence/W08/0183-*`.

## 11. Successor (the follow-up of D-0139)

Everything of points a to e is done. No workspace source was changed; new files only (§11.9). No permission
refusal occurred. No unexplained failure occurred (nothing under `evidence/spurious/`).

### 11.1 Step a: the final prototype and the probe rows

Rebuilt in the scratch copy from `0183-prototype.diff`; variant E1 deleted (`ownInitializerLabels`,
`variantE1`, `implicitInitializer`, its two calls in `visit(_: MemberAccessExprSyntax)`, `import Foundation`);
point 2 added in `libraryType(_ expression:)` (`ModeCFallbackContexts.swift`): a `TupleExprSyntax` with one
unlabelled element names what its element names, and a member access whose name is the keyword `self` names
what its base names; both recursive, so `((T))`, `(M.T).self.init(…)` and `(T).init(…)` are recognised too.
Point 3 is the predecessor's `#error`, unchanged. The final diff (`evidence/W08/0183-prototype.diff`, 387
lines: `CToB.swift` +13, `ModeCFallbackContexts.swift` +110 −68, `ModeCWriter.swift` +79, `docs/b-to-c.md`
+3 −10) has no E1 and replaces the old one.

Harness rows (`evidence/W08/0183-probes/results-successor.log`):

| probe | English prints | Mode C (twin, no E1, two call forms) | outcome |
|---|---|---|---|
| q01 `T.self.init(l:)` | `1 own done` | `1 own done` | right |
| q03 `(T)(l:)` | `1 own 2 own 1 done` | `1 own 2 own 1 done` | right |
| x21 | `1 2 3 4 5 done` | `1 2 3 4 own opt 5 own opt done` | calls 2 (`T.self.init`) and 3 (`(T)(…)`) right now; calls 4 (metatype value) and 5 (implicit `.init` on `T?`) SILENT: the documented limit |
| x04 own variadic | `1 own 2 2 own 1 done` | compile error at `main.gikh:7`: `gikh: this initializer has a variadic parameter and an argument label of a variadic initializer of the library; …` | loud (`#error`), accepted |
| h01 | `1 2 3 done` | `1 2 3 own done` | SILENT at the implicit `.init` (call 3): documented limit |
| x16 | `16 1 own seq 2 3 4 own seq 5 own opt done` | `16 1 own seq 2 3 own opt 4 own seq 5 own opt done` | SILENT at the implicit `.init` (call 3): documented limit |
| x18 | `1 2 default 3 4 default done` | `1 2 default 3 default 4 default done` | SILENT at the implicit `.init` (call 3): documented limit |

### 11.2 Step b: the held tests

`Tests/Fixtures/T0183/held/` (five files, six suites, **73 tests**; `scripts/test-counts/T0183` = 73), fixtures
`Tests/Fixtures/T0183/meaning/` (35 programs, `README.md` maps them to the probes),
`evidence/W08/0183-tests-before-lock.sha256` (93 files). They use only declarations that exist at the head, so
they compile there: **no skeleton diff is needed** and none was written.

| suite | tests | pins |
|---|---|---|
| `T0183_1_TwinText` | 22 | the TEXT on the T0140 fixture manifest, each case as the exact Mode C lines plus C→B giving the Mode B text back: the Yiddish-labelled declaration first on its line, `; ` and the twin after it; single name → internal name; other labels unchanged; a label of ANY entry; any extended thing (own type, other library type, qualified, `Optional`, `Array where`, nested, a name the target declares); attributes, `public`, `init?`, generics, defaults and `where` carried; `try`, `await`, `rethrows`; `inout` → `&`; `@autoclosure` → call (with `try`/`await`), `@escaping` passed on; `_ x`, `l _`, `_` (generated `gikh_p<index>`); a multi-line signature (twin on the closing brace's line, no line added); one-line extension; inside `#if`; NO twin in a struct/class/enum body, for a protocol requirement, in a type nested in an extension, without an entry label, for a function, when the English label equals the Yiddish, without initializer entries; the `#error` (whole text, its line, the neighbours still twinned); a variadic parameter without an entry label left alone; the source-map entry and the fallback use of a twin (class `variadic`, task 0095, positions); C→B removes twin and separator and B→C of that is the same text again |
| `T0183_2_CallForms` | 7 | `T.self.init(…)` (also qualified, umbrella, the reference by labels) and `(T)(…)` (also `((T))`, `(M.T)`, `(T).init`, `(M.T).self.init`); what does not name the library type is left alone (two-element tuple, labelled element, own type, a name the target declares, a label of no entry, another member after `.self`, a metatype value); the forms rule B had (bare, `.init`, `M.T`, umbrella, `M.T.init`, reference, `self.init`/`Self`/`Self.init` in an extension of the type); an implicit `.init` is left alone whatever the program or the facts declare and no `gikh_` label is written; the own declaration is not rewritten and every form on an own type keeps its Yiddish labels |
| `T0183_3_Meaning` | 23 | whole programs converted, compiled and RUN, Mode C's output equal to the English: n3 (control), q01, q03, q10, q11, q07, x20, x17 (`ModelContainer`, `Schema`), a1, a2, s3, pe2, pe4, the seven of review 29 (h02, h03, h04, h05, h07, h10, h11); a2, s3, pe4 again with `--no-target-facts` |
| `T0183_3_MeaningOwnTypes` | 11 | q04 (F3: `struct Box { init(for n: Int) }` by implicit `.init`), x07 (the extension variant, thirteen call forms), x19; x11 (failable, throwing, async), x14 (parameters), x15 (attributes, actor, class, isolation), x12 (`@Model`); x13 in three files, also with `--no-target-facts`; x04: `to-hybrid` succeeds, the compiler stops with the one error `main.gikh:7: … error: gikh: this initializer has a variadic parameter …`; x05 a compile error without the rejected label |
| `T0183_4_Limits` | 6 | h01, x16, x18, x21 and m5 with an English module, each named `limit_…`; m5 with a Gikh module is right |
| `T0183_5_ToolAndRemovals` | 4 | the fallback report of a twinned file through the tool (the call's label row and ONE row for the twin: line 11, column 8, `variadic`, `0095`, the whole twin, empty Yiddish); Mode C through the tool (declaration line, `}; ` + twin line, the call, one line per Mode B line); `gikh verify` reports `no problems` on four twinned directories (one with the `#error`); `gikh_writeTheTypeNameBeforeInit` occurs in no file of `Sources/` and `docs/` |

The round trip is checked the way the locked suites do it (`T0104.expectRoundTrip`: `CToB.transpile` of the
Mode C text with its source map, both sides through `ModeBFormatter`), with this suite's keyword table.

### 11.3 Red and green

- **Red at the head** (`c5959250` sources in the scratch copy; `evidence/W08/0183-red-run.log`): 73 tests, **63
  fail, 10 pass**, no crash, no hang, 46 s. The ten that pass are controls: `theFormsRuleBHadAreKept`,
  `selfInAnExtensionOfTheTypeIsKept`, `theNewFormsOnWhatDoesNotNameTheLibraryTypeAreLeftAlone`,
  `noTwinForAnInitializerInATypesBody`, `noTwinWithoutALabelOfAnEntry`, `noTwinWithoutVariadicInitializerEntries`,
  `aVariadicParameterWithoutAnEntryLabelIsLeftAlone`, `cToBRemovesTheTwinAndItsSeparator` (the head's rewritten
  declaration round-trips too), `control_anOwnInitializerWithAnEntryLabelAndALabelOfItsOwn`, and
  `limit_anInitializerDeclaredByAnEnglishModule` (the same limit at the head).
- **Green on the prototype** (`evidence/W08/0183-green-run.log`): 73 pass, 5 known issues (the five limits), 48 s.
- **Whole suite on the prototype** (`evidence/W08/0183-full-run-successor.log`): 1188 tests = 1115 + 73 in 166
  suites, 70 s; **21 fail, all in the seven `T0157_*`/`T0158_*` suites** (red by design); the locked
  `T0163_1`, `T0163_2`, `T0164`, `T0165` pass.
- **The five apps** (`evidence/W08/0183-apps-successor.log`): `gikh to-hybrid Examples/<app>/Sources` with the
  head's tool and the prototype's: Mode C, `.gikhmap` and fallback reports byte-identical (charts 36 rows, cli
  33, swiftdata 76, swiftui 44, viewer 25).

One line of `T0183_2` (`(T.self)(…)`, not valid Swift, so nothing to pin) was removed after the red and the
whole-suite runs; the green run above is of the final files. The removed line failed at the head like its
neighbours, so the red numbers are unchanged.

### 11.4 Step c: locked tests

**None must change** with points 2 and 3 in: the whole run above has no failure outside `T0157_*`/`T0158_*`,
`Tests/GikhCoreTests/W04Support.swift` needs nothing, and nothing is under
`evidence/W08/0183-proposed-lock-change/` (not created). `python3 -I scripts/testlock.py verify` complains
only about this task's new, not yet locked files. Two locked comments become stale, not wrong: `T0163_1`'s
header and the doc comment of `anOwnInitializerInAnotherFileWithoutTheFacts` speak of the declaration being
"rewritten"; their assertions hold.

### 11.5 Mutations (`evidence/W08/0183-mutations.md`, runner `0183-mutate.py.txt`)

24 mutations of the prototype, each built and run against the 73 tests: **24 of 24 killed**.

| mutation | what | failing tests | one of them |
|---|---|---|---|
| M01 | twins only in an extension of a library type | 35 | `aDeclarationOnOneLineWithItsExtension` |
| M02 | twin only when ALL labels are entry labels | 12 | `aDefaultedParameterOfAMoreSpecificType` |
| M03 | twin on a new line | 22 | `aDeclarationOnOneLineWithItsExtension` |
| M04 | no `try` in the forwarding | 8 | `aDefaultedParameterOfAMoreSpecificType` |
| M05 | no `await` in the forwarding | 4 | `anAsyncInitializerIsForwardedWithAwait` |
| M06 | `inout` forwarded without `&` | 3 | `anInoutParameterIsForwardedWithAnAmpersand` |
| M07 | `@autoclosure` forwarded without the call | 3 | `anAutoclosureParameterIsForwardedAsACall` |
| M08 | own variadic parameter: a twin instead of `#error` | 3 | `anOwnVariadicParameterGivesAnErrorDirectiveInTheTwinsPlace` |
| M09 | initializers inside `#if` get no twin | 1 | `anInitializerInsideIfConfigInAnExtensionHasATwin` |
| M10 | twin also when the English label equals the Yiddish | 1 | `noTwinWhenTheEnglishLabelsEqualTheYiddishOnes` |
| M11 | twin starts at `init` (attributes and modifiers dropped) | 7 | `aDefaultedParameterOfAMoreSpecificType` |
| M12 | `T.self` not recognised | 5 | `limit_aMetatypeValueAndAnImplicitInitWithALowerRankedOwnInitializer` |
| M13 | `(T)` not recognised | 2 | `limit_aMetatypeValueAndAnImplicitInitWithALowerRankedOwnInitializer` |
| M14 | `(l: T)` (a labelled tuple element) counts as the type | 1 | `theNewFormsOnWhatDoesNotNameTheLibraryTypeAreLeftAlone` |
| M15 | `T.<any member>` counts as `T.self` | 1 | `theNewFormsOnWhatDoesNotNameTheLibraryTypeAreLeftAlone` |
| M16 | C→B keeps the twin (its removal deleted) | 17 | `aDeclarationOnOneLineWithItsExtension` |
| M17 | the twin keeps the Yiddish labels | 56 | `aDeclarationOnOneLineWithItsExtension` |
| M18 | twins for initializers in a class body too | 2 | `aModelClass` |
| M19 | the twin is reported in another class | 2 | `theFallbackReportHasOneRowPerTwin` |
| M20 | only the labels of the FIRST initializer entry count | 20 | `aLabelOfAnyEntryCountsAndEveryEntryLabelIsWrittenInEnglish` |
| M21 | one generated name for every unnamed parameter | 2 | `everythingAtOnce` |
| M22 | an unlabelled parameter `_ x` forwarded WITH a label | 4 | `anInitializerDeclaredByAGikhModuleIsRight` |
| M23 | the twin forwards with the ENGLISH labels (to itself) | 50 | `aDeclarationOnOneLineWithItsExtension` |
| M24 | the rejected label back: implicit `.init` refused again (first label rewritten) | 29 | `aModelClass` |

M09, M10, M14 and M15 are each killed by exactly one test; the others by two or more.

### 11.6 Choices no decision settles (for the orchestrator to record)

1. **The text is pinned exactly**, as the prototype writes it: `; ` as separator, the signature on one line
   with one space for every line end and comment (so `init( for א: Int, plan ב: Int )` for a multi-line one),
   the body `{ [try] [await] self.init(…) }`, `gikh_p<index>` for a parameter without a name, the whole
   `#error` message. An implementation that writes an equivalent text needs a lock change of `T0183_1`; the
   run-and-compare suites do not depend on the text.
2. **The fallback report and the source map of a twin** are pinned as prototyped (the predecessor's choice 3):
   one inserted `fallback` entry, one use of class `variadic`, task 0095, at the position after the `}`, the
   whole twin as `english`, empty `yiddish`. The same for the `#error`. `scripts/examples/fallbacks.py`
   (W09a.10) was not run on such a row: no app has one.
3. **The two new forms are recursive** (`((T))`, `(M.T).self.init`, `(T).init`, `T.self.init(l1:l2:)` as a
   reference); a labelled or several-element tuple and a metatype value are not the type.
4. **The limits** are pinned twice in each test: the equality with the English inside `withKnownIssue` (the
   test fails the day the limit is lifted) and the current wrong output asserted beside it (any other change
   is noticed). The names begin with `limit_`. This does pin a wrong output, said to be wrong in the name, the
   comment and the known-issue text.
5. **x04**: pinned as "`to-hybrid` succeeds, the compiler refuses with exactly one error at `main.gikh:7`".
   An implementation that refuses in `to-hybrid` instead fails this test.
6. **The rejected label**: the test looks for the stem `gikh_writeTheTypeNameBeforeInit` in the `.swift`,
   `.md`, `.yaml`, `.txt` files of `Sources/` and `docs/`. It says nothing about `DECISIONS.md`, `tasks/` or
   `evidence/`, which keep the history.
7. **`docs/b-to-c.md`**: the prototype diff replaces the paragraph on the implicit `.init` of §4.7 by four
   lines marked "PROTOTYPE TEXT" only so that the test of choice 6 is green; the implementer writes the
   section (the twin, the two forms, the `#error`, the limits).
8. **The three program suites are `.serialized`** (each test runs the compiler twice); together they add
   about 50 s to `swift test`.
9. **Fixture keywords** `אריינארויס` (inout), `עפנטלעך` (public), `ווידערווארפט` (rethrows) are placeholders
   added in the test's own keyword table.
10. **`rethrows`** is forwarded with `try` (the prototype treats it as throwing); pinned.

### 11.7 What a wrong implementation could still pass

- A parameter pack, `consuming`/`borrowing`/`isolated` parameters, a property wrapper or result builder on a
  parameter, `private`/`fileprivate` access: not tested (the predecessor's "not probed" list).
- A twin in a `#if` branch that is not compiled; a twin colliding with a hand-written Latin-labelled
  declaration (x08: `invalid redeclaration`); insertions other rules make inside the signature.
- The documentation is only checked for the ABSENCE of the rejected label, not for describing the rule.
- An English other module beyond m5; the m1 to m4 programs are not fixtures.
- That the twin needs no target fact is tested by three programs with `--no-target-facts` and one unit test
  with facts; a rule that reads facts only in shapes these do not have would pass.

### 11.8 Not done

- Nothing of points a to e is open. Not in the brief and not done: the `DECISIONS.md` entry D-0139, the task
  file, the real text of `docs/b-to-c.md` §4.7, the implementation.
- The red run was not repeated after the one-line removal of §11.3.

### 11.9 Files and cleaning

Added or replaced by the successor, all new files of this task: `Tests/Fixtures/T0183/` (`held/` five suites,
`meaning/` 35 programs, `README.md`), `scripts/test-counts/T0183`, and under `evidence/W08/`:
`0183-prototype.diff` (replaced: final, no E1), `0183-twin-report.md` (§11), `0183-probes/results-successor.log`,
`0183-red-run.log`, `0183-green-run.log`, `0183-full-run-successor.log`, `0183-apps-successor.log`,
`0183-mutations.md`, `0183-mutate.py.txt`, `0183-tests-before-lock.sha256`. No existing file under `Tests/`,
`scripts/`, `Spikes/`, `Sources/`, `docs/` or `lexicon/` was touched; no commit, no jj command that writes.

Cleaning: the scratch copy's `.build`, the probes' binaries and the comparison directories are deleted
(scratch: 96 MB of sources, logs and three tool binaries); the workspace's `.build` (a 12 KB stub from before
this run) is deleted; the workspace is 35 MB.

VERDICT: DONE
