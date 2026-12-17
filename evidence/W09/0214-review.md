# Task 0214: independent review (SwiftData model names in Mode C, the forwarder rule)

Reviewer: rev-0214 (claude-opus-5-5), one round (D-0164). Workspace `.worktrees/t0227`, on top of the
implementer's last change `wztwnozv`. The reviewer wrote none of the reviewed code.

## 0. Read

D-0179 (item 6), D-0183, D-0164, D-0180; `evidence/W09/0214-impl-report.md`, `0214-tests-report.md`,
`0178/diagnosis.md`, `0214-headless-proof/`, `0214-proposed-lock-change/` (README, four patches and the
PROGRESS table patch); `jj diff --from attempt-003 --to wztwnozv Sources docs`, the whole of
`Sources/GikhCore/ModeCModels.swift`; the swiftdata example's regenerated Mode C (`Models` and every file
that uses a model).

First reading of the code (to be confirmed by the runs below):

- The swiftdata example's Mode C is as D-0179 item 6 says: three classes with English names and aliases,
  13 persisted properties with forwarders, `@Transient` left alone, the initializers assign `self.<ASCII>`,
  every `#Predicate` member and every key path given to `@Query` / `SortDescriptor` / `@Relationship` is ASCII.
- Suspected: a key path or predicate whose root is a NON-model type falls back to "the one ASCII name every
  model gives that Yiddish name" (`Table.ascii(_:of: nil)` is called with `known == false` also when the root
  is a known non-model type), so a non-model property with the same Yiddish name as a model property would be
  renamed. To be tested.
- Suspected: D-0183 point 10 (a `let`, several bindings, no type annotation) is skipped silently; what the
  store then does is to be tested.

Both suspicions were checked by the runs below: the first is real but small (F3); the second is the
one blocking finding (F1).

## 1. Is the rule sound for the swiftdata example and an ordinary SwiftData program?

**The example.** Mode C regenerated with `gikh to-hybrid Examples/swiftdata/Sources`. `Models`: `Author`,
`Tag`, `Book` with `}; typealias ״מחבר = Author` etc.; 13 persisted properties with ASCII names and forwarders;
`@Transient var איז־אױסגעהױבן` left alone; the initializers assign `self.name`, `self.title`, … Every file that
uses a model: type positions are ASCII (`[Book]`, `FetchDescriptor<Book>`, `#״פּרעדיקאַט<Book>`); every
`#Predicate` member is ASCII (`בוך.title`, `בוך.author?.name`, `בוך.tags.contains { עטיקעט in עטיקעט.name == … }`,
`בוך.pageCount`, `בוך.rating`, `בוך.isFavorite`); every key path given to `@Query`, `SortDescriptor`,
`@Relationship` is ASCII (`\Book.pageCount`, `\Tag.name`, `\Book.author`, `\Tag.books`); the extension of
`Book` and all views use the Yiddish forwarders. No wrong and no missed rename found. Line counts of all 10
files equal the base's; C→B (`gikh to-yiddish` with the maps) gives the 10 `.gikh` files back byte for byte.

**Adversarial programs** (scratch, Mode A text with Yiddish names → `to-yiddish` → `fmt` → `to-hybrid` →
swiftc against the built library → run; "store" = in memory and on an SQLite file). C→B was byte-identical for
every program in every row.

| # | Program | Result |
|---|---|---|
| P1 | three models; predicate through a chain `$0.מחבר?.פֿאַרלעגער?.נאָמען`; sort on an optional property and on an optional chain `\״בוך.מחבר?.נאָמען`; `\.זײַט־צאָל` with no root; a Codable enum property and a captured enum local in a predicate; a Codable struct property; `@Transient`; to-many `.contains { ב in ב.טיטל == … }` | store, exit 0, results right in memory and on disk |
| P2a/P2c | a non-model struct `״אינפֿאָ` with a property `טיטל` (same Yiddish name as the model's): `#Predicate<״בוך> { $0.טיטל == אינפֿאָ.טיטל }`; `#Predicate<״אינפֿאָ> { $0.טיטל == … }` | compile error `״אינפֿאָ has no member 'title'`, **but the base does the same**: the rename comes from task 0100's `macro-argument` rule (report row class `macro-argument`, task 0100), not from 0214. Pre-existing; follow-up FU-1 |
| P2b/P2d | `SortDescriptor(\״אינפֿאָ.טיטל)` on the non-model struct | 0214 renames it to `\״אינפֿאָ.title` (new error at that column; the base has none). Not reachable in a working program today: the library's `SortDescriptor` has neither `compare` nor `sorted(using:)` in Yiddish, so the program does not build at the base either. F3 (fix below) |
| P3 | a captured MODEL in a predicate (`$0.טיטל == ערשט.טיטל`) | does not compile in Swift itself (Book is not Codable): not a Gikh matter |
| P4 | SwiftUI view: `@״אָנפֿרעג(filter: #Predicate…, sort: \״בוך.טיטל, order:)`, `@Query(sort: [SortDescriptor(\״מחבר.נאָמען)])`, `_ביכער = Query(filter:sort:)` in `init` | typechecks; every key path and member ASCII |
| P5a/P5c | `let טיטל: …` / `var טיטל: String, צאָל: Int` in a model | SwiftData's own macro refuses both at compile time (same in English): harmless |
| **P5b** | **`var צאָל = 0` (no type annotation) in a model** | **compiles, then aborts when the container is made** (`NSInvalidArgumentException … attempt to insert nil object`, exit 250); the English program with `var count = 0` runs. No word from B→C. **F1, blocking** |
| P6 | models nested in `enum ״ביבליאָטעק` and in an extension of it; key path `\״ביבליאָטעק.״צעטל.טיטל` in a `SortDescriptor` | predicate fine; the qualified key path is NOT renamed: `Fatal error: Couldn't find \Label.טיטל on Label` at the fetch. F2 (follow-up) |
| P7 | two models whose names table gives `Item` and `item` | both get the fixed spelling (`Y_gs_z_a_pt_kf`, `Y_gs_b_u_kf`); store on disk, exit 0 |
| — | `#Unique` / `#Index` | not reachable: the library has no Yiddish `#Unique`/`#Index` macro (`no macro named '״אײנציקאַרטיק'`). Also `readBySwiftData` looks only at `MacroExpansionExprSyntax`, and `#Unique<M>([\.x])` in a class body is a `MacroExpansionDeclSyntax`: D-0183 point 5's mention of `#Index`/`#Unique` would not hold when the library gets them. FU-3 |
| — | `@Relationship(inverse:)` without `deleteRule:` | stays `@״באַציִונג`, "unknown attribute" — task 0227's macro table, not 0214 (FU-4) |

## 2. Does anything else change?

`gikh to-hybrid` of all five apps with the base binary (`attempt-003`'s seven changed source files, built in
scratch) and with this one: **charts, cli, swiftui, viewer: Mode C, `.gikhmap`, fallback report and log
byte-identical.** swiftdata: only the model renames; its non-`model-name` report rows are identical (requirement
10/2, variadic 3/3, macro 10/6, macro-argument 15/7, key-path 8/3), plus `model-name` 140/16.

`swift test --filter 'T0183|W07_6|W09_6|T0227|T0214'` (unpatched): 188 tests, 68 fail = 63 of T0183 (the five
suites with 20/4/14/19/5 + T0183_5 as in `0183-tests-forward-report.md`; the two model-related ones,
`aModelClass` and `modelContainerAndSchema`, fail for the same rejected-label reason as before) + 2 of T0214_1 +
3 of T0227_2 (the lock-change cases). W07_6 (both suites), W09_6, T0214_2, T0227_1, T0227_3 pass.

## 3. The four proposed lock patches

Each applied alone in the working copy, then all together; `jj restore Tests scripts PROGRESS.md` afterwards.
LOCK, LOCK-PINNED and LOCK-AFTER fail in every run (locked files edited); each check is judged on its own line.

**(1) T0214_1 helper.** Diagnosis right in effect, wrong in one detail: `range(of: "var ")` finds the FIRST
`var `, so on a forwarder line the helper reads the stored name and then the type `״גאַנץ;` (with the `;`),
which never equals `״גאַנץ` — hence `[]`. (The README says it "takes the last `var `".) The first hunk (stop at
`;`) is minimal and right; with it `differentYiddishNamesGiveDifferentAsciiNames` fails on a mutant giving two
names one ASCII name (emulated: the set of the first four shrinks). **The second hunk is too loose:** keeping only
lines with `"; var "` drops exactly the line of a property B→C would leave Yiddish without a forwarder; emulated
on the real Mode C, that mutant gives 6 names ≥ 5 and passes. Correction (keeps the enum's computed `טיטל {`
out, keeps every stored line in):

```diff
-        let stored = models.split(separator: "\n").filter { $0.contains("; var ") }.joined(separator: "\n")
+        let stored = models.split(separator: "\n").filter { !$0.hasSuffix("{") }.joined(separator: "\n")
```

(comment: "Only declarations that do not open a body: the enum's computed `טיטל {` keeps its name.") With it:
real Mode C passes (`id, name, name, title, summary, birthYear, pageCount, rating`), both mutants fail;
`swift test --filter` of the two tests: 2/2 pass.

**(2) T0227_2.** `all-five.expected` changes only in the model's lines (class, property + forwarder, alias,
`[Y_gs_b]`, `\Y_gs_b.name`, `#״פּרעדיקאַט<Y_gs_b>`); the macro lines (`@Attribute(.unique)`, `@״אָנפֿרעג`,
`persistentModelID`, `@Transient`, `main`) are as before, so 0227's claim is pinned as before. One small
loosening: `theFixtureWithAllFiveIsWrittenAsExpected` moves from the source map's fallback entries to the
`FallbackUse` list. Optional tightening that keeps the source map in the test (not run by the reviewer):

```diff
-            file.fallbacks.filter { $0.fallbackClass != "model-name" }.map(\.english)
+            file.sourceMap.entries.filter { $0.kind == .fallback }.map(\.swiftText)
+                .filter { name in !file.fallbacks.contains { $0.fallbackClass == "model-name" && $0.english == name } }
```

`swift test --filter T0227`: 35/35 pass.

**(3) `fallbacks.py`.** As proposed, a `model-name` row only needs an existing task file of any kind, and the
script never checks that the row is a model name. Mutant: one `macro` row relabelled `model-name` (task 0098) —
caught **only** by the PROGRESS counts (macro 9/5 vs 10/6); with the table updated to match, a missing word would
hide in the class and could cite any task. Correction (verified: the real report passes; the relabelled row fails
on the task; the same row with task 0214 fails as "not a model or a forwarded property"):

```diff
-FORCED = {"model-name"}
+FORCED = {"model-name": "0214"}
@@
-    elif task_kinds[tid] != "fallback" and r["class"] not in FORCED:
+    elif r["class"] in FORCED:
+        if tid != FORCED[r["class"]]:
+            problem("class %s: task %s, not %s (%s:%d)" % (r["class"], tid, FORCED[r["class"]], r["file"], r["line"]))
+    elif task_kinds[tid] != "fallback":
         problem("task %s (class %s) has kind = %r, not \"fallback\"" % (tid, r["class"], task_kinds[tid]))
@@ after `if not modec_files: … problem("the Mode C directory %s holds no .swift file" % modec)`
+# D-0183: a model-name row is a model's ASCII name (the alias's target), a forwarded stored property, or `newValue`.
+modec_text = "".join(open(p, encoding="utf-8").read() for p in modec_files)
+forced_names = set(re.findall(r"typealias \S+ = ([A-Za-z_][A-Za-z0-9_]*)", modec_text))
+forced_names |= set(re.findall(r"\{ get \{ ([A-Za-z_][A-Za-z0-9_]*) \} set \{", modec_text)) | {"newValue"}
+for r in rows:
+    if r["class"] in FORCED and r["english"] not in forced_names:
+        problem("class %s: %r (%s:%d) is not a model or a forwarded property in Mode C" % (r["class"], r["english"], r["file"], r["line"]))
```

With the patch as proposed (and the PROGRESS table patch): W09d.10 PASS; W09a.10, W09b.10, W09c.10, W09e.10 PASS.
W11 reads `CLASSES` from this file: its tables gain a `model-name` column (0 in the baseline); W11.2's comparison
of swiftdata then shows +140 rows, which W11's procedure must record (as the implementer says).

**(4) `FORWARDER` and 14 entries.** Entries match exact multisets, so a real witness difference planted on a
forwarder line makes it "changed" (mutant run on `match()`: listed 0, changed 1) — the kind cannot excuse an extra
difference there. But the kind itself is not checked: a `C: FORWARDER: App.LibraryFilter.allBooks.getter …` entry
planted on `case allBooks, favorites, longBooks` (no model, no forwarder) is accepted (listed 1). Lists are
reviewed lock changes, so this is not blocking; a cheap guard (verified: the 14 real entries load with no error;
the planted one is refused):

```diff
             if k.group(1) not in KINDS:
                 …
                 continue
+            if k.group(1) == "FORWARDER":
+                fw = re.match(r"^\S+\.([A-Za-z_][A-Za-z0-9_]*)\.(?:getter|setter) : ", k.group(2).strip())
+                if field != "C" or not fw or not re.search(r"\bvar %s\s*:" % re.escape(fw.group(1)), cur.text or ""):
+                    errors.append("line %d: a FORWARDER row is a `C:` getter or setter of the property its line declares" % n)
+                    continue
             (cur.a if field == "A" else cur.c)[k.group(2).strip()] += 1
```

With the patch: W09d.11 PASS (15 differing lines, 15 listed: FORWARDER 28, OPTIONAL 1). The 14 entries name
exactly each line's getter and setter; the reason text is accurate.

## 4. The store

`scripts/w09/t0214-store.sh` (built tree): `PASS names`, `PASS fixed`, `t0214-store: passes`. The headless proof
recompiled by me against the regenerated Mode C `Models.swift`: `PASS`, its first nine lines identical to the
recorded `output.txt`, tables `ZAUTHOR ZBOOK ZTAG Z_2TAGS`.

**English and Yiddish builds on one store** (the English original's `Models.swift` from `.mode-a`, and the
Yiddish Mode C `Models.swift`, each with a small writer/reader): each build reads its own store. Across builds the
store **opens** both ways (same entities and attributes, no migration error) **but no book can be read**:
`Fatal error: Failed to decode a composite attribute: … name: status … Cannot initialize ״לײענונג־סטאַטוס from
invalid String value finished` (and the reverse with `פֿאַרענדיקט`). The enum's raw values are its case names, which
differ by language; any such value, and any Codable value keyed by Yiddish names, differs too. So D-0179 item 3's
reason ("an English and a Yiddish build then read the same store") holds for the schema only, not for the data.
For the user's L1 decision this weakens the case for English names over the fixed spelling; it is no defect of
the implementation.

## 5. D-0183

Recorded truthfully, with these corrections:

- **Point 1** — the build uses only the lexicon; `gikh to-hybrid --project` puts the project's names table
  first. When a project's table gives a model an English name other than the lexicon's reading, to-hybrid and the
  build write different Mode C (W09x.7 would catch it in an example; in a user's project the store's names would
  depend on the tool). The *Why* says they must be the same, but the order stated makes them differ. Not hit by the
  examples (W09d.7 PASS). **For the user.**
- **Point 5** — `#Index`/`#Unique` are listed as read, but the code does not see them in their declaration form
  and the library has no Yiddish macros for them (FU-3).
- **Point 6** — true as written; its consequence (a key path whose explicit root is a non-model type falls back
  to the by-name rename) is not said (F3).
- **Point 10** — "left as they are" is not harmless for an un-annotated `var`: the program aborts at run time (F1).
  `let` and several bindings are refused by SwiftData itself. A member inside `#if` is presumably the same abort
  (not run; FU-2). A nested model referenced by a qualified name aborts on a sort key path (F2).
- **For the user (design):** the naming order and the build/to-hybrid difference (point 1); the fixed spelling
  (point 2: it reaches the store as column names such as `ZY_T_Y_T_L`); point 11 (only SwiftData's macro); the
  class `model-name` kept out of the missing-word counts (point 7, it changes W11's figures); and the cross-build
  store finding of §4 against D-0179 item 3.

## Findings

**F1 (BLOCKING, D-0164: an ordinary program on the normal build path, silent until run).** A persisted `var`
without a type annotation in a SwiftData model keeps its Yiddish name and Core Data aborts when the container is
made; B→C says nothing. Correction (`Sources/GikhCore/ModeCModels.swift`): such a `var` gets an `#error` on its
own line, so the build stops with a message mapped to the Mode B line. Also includes F3's two lines. Built in
scratch: P5b now fails at compile time with `Models.gikh:5:30: error: a stored property of a SwiftData model needs
a type annotation in Gikh (D-0183 point 10)`; C→B still byte-identical; P1 still passes; the Mode C, maps and
reports of all five apps are byte-identical to the implementation's.

```diff
--- a/Sources/GikhCore/ModeCModels.swift
+++ b/Sources/GikhCore/ModeCModels.swift
@@ -234,12 +234,16 @@
     /// an identifier pattern and a type annotation, no accessor but `willSet`/`didSet`, not
     /// `static`, `class` or `lazy`, without `@Transient`.
     var properties: [Property]
+    /// Persisted `var`s without a type annotation: the forwarder cannot be written, so B→C puts an
+    /// `#error` on their line rather than leave a Yiddish attribute name for Core Data to abort on.
+    var untyped: [VariableDeclSyntax] = []
 
     static func all(in file: ModeCRuleFile, words: ModelWords) -> [ModelDeclaration] {
         final class Finder: SyntaxVisitor {
             let file: ModeCRuleFile
             let words: ModelWords
             var found: [ModelDeclaration] = []
+            var untyped: [VariableDeclSyntax] = []
             init(file: ModeCRuleFile, words: ModelWords) {
                 self.file = file
                 self.words = words
@@ -250,18 +254,19 @@
                     $0.as(AttributeSyntax.self).map { words.isModelMacro($0, in: file) } ?? false
                 }
                 if isModel {
+                    untyped = []
+                    let properties = node.memberBlock.members.compactMap { property($0.decl) }
                     found.append(
                         ModelDeclaration(
-                            yiddish: file.modeB(node.name) ?? node.name.text, node: node,
-                            properties: node.memberBlock.members.compactMap { property($0.decl) }))
+                            yiddish: file.modeB(node.name) ?? node.name.text, node: node, properties: properties,
+                            untyped: untyped))
                 }
                 return .visitChildren
             }
             private func property(_ decl: DeclSyntax) -> Property? {
                 guard let variable = decl.as(VariableDeclSyntax.self), variable.bindingSpecifier.tokenKind == .keyword(.var),
                     variable.bindings.count == 1, let binding = variable.bindings.first,
-                    let pattern = binding.pattern.as(IdentifierPatternSyntax.self), let type = binding.typeAnnotation?.type,
-                    let name = file.modeB(pattern.identifier)
+                    let pattern = binding.pattern.as(IdentifierPatternSyntax.self), let name = file.modeB(pattern.identifier)
                 else { return nil }
                 let modifiers = variable.modifiers.map(\.name.tokenKind)
                 if modifiers.contains(.keyword(.static)) || modifiers.contains(.keyword(.class))
@@ -281,6 +286,10 @@
                         })
                     else { return nil }
                 }
+                guard let type = binding.typeAnnotation?.type else {
+                    untyped.append(variable)
+                    return nil
+                }
                 return Property(yiddish: name, type: type.trimmedDescription, name: pattern.identifier, declaration: variable)
             }
         }
@@ -406,6 +415,14 @@
                 ModeCPlan.Insertion(
                     text: "; \(access)typealias \(model.yiddish) = \(ascii)", kind: .text, fallbackClass: ModelNames.fallbackClass,
                     task: ModelNames.task, reports: [report(ascii, model.yiddish)]))
+            for variable in model.untyped {
+                guard let last = variable.lastToken(viewMode: .sourceAccurate) else { continue }
+                insert(
+                    after: last,
+                    ModeCPlan.Insertion(
+                        text: "; #error(\"a stored property of a SwiftData model needs a type annotation in Gikh (D-0183 point 10)\")",
+                        kind: .text, fallbackClass: ModelNames.fallbackClass, task: ModelNames.task))
+            }
             for property in model.properties {
                 guard let index = file.index(of: property.name), current.rewrites[index] == nil,
                     let entry = table.properties[name]?[Array(property.yiddish.unicodeScalars)],
@@ -580,6 +597,8 @@
             if let root = node.root?.as(IdentifierTypeSyntax.self) {
                 model = table.model(ofType: String(String.UnicodeScalarView(file.name(root.name))))
                 known = model != nil
+                // A key path rooted at a type that is no model names that type's members.
+                if !known { return .visitChildren }
                 // The root is a type position like any other here (outside SwiftData it stays
                 // Yiddish: the key path is the forwarder's there).
                 if let model, let ascii = table.models[model] { rename(root.name, to: ascii) }
```

**F2 (follow-up; silent run-time abort, but recorded in D-0183 point 10 and not an ordinary pattern of the
examples).** A model nested in a type and named qualified in a key path SwiftData reads
(`SortDescriptor(\״ביבליאָטעק.״צעטל.טיטל)`) is not renamed: `Fatal error: Couldn't find \Label.טיטל`. Relevant
to the `VersionedSchema` migration pattern. Sketch: in `visit(_ node: KeyPathExprSyntax)`, when the root is not a
model, treat leading components that name a model as the root (rename it, then continue).

**F3 (non-blocking, included in F1's diff).** A key path read by SwiftData whose explicit root is a non-model
type is renamed by the Yiddish name alone (`\״אינפֿאָ.title`). Unreachable in a building program today (the
library's SortDescriptor cannot be used on such a type in Yiddish), hence not blocking.

**Lock patches:** (1) needs the one-line correction of its second hunk (§3); (3) should take the tightening of
§3 before it is locked; (2) and (4) are acceptable as they are, with the optional tightenings of §3.

## Runs

| Run | Result |
|---|---|
| `to-hybrid` of the 5 apps, base binary vs this one | 4 apps byte-identical; swiftdata: only model renames, non-model rows identical, 10/10 round trips |
| `swift test --filter 'T0183\|W07_6\|W09_6\|T0227\|T0214'` (unpatched) | 188 tests, 68 fail: 63 T0183 (as before) + 2 T0214_1 + 3 T0227_2; W07_6, W09_6, T0214_2 green |
| patch 1: `swift test --filter T0214` | 59/59 pass; corrected hunk: the 2 tests pass |
| patch 2: `swift test --filter T0227` | 35/35 pass |
| patch 3 (+ PROGRESS table): W09d.10, W09a.10, W09b.10, W09c.10, W09e.10 | PASS ×5 |
| patch 4: W09d.11 | PASS (FORWARDER 28, OPTIONAL 1; 0 unlisted, 0 changed, 0 stale) |
| all four: W09d.7, W09d.12, W09.14 | PASS ×3 |
| all four (patch 1 corrected): `swift test --filter 'T0214\|T0227'` | 94/94 pass |
| LOCK, LOCK-PINNED, LOCK-AFTER | FAIL in every run (locked files edited for the review; restored after) |
| `scripts/w09/t0214-store.sh` | PASS names, PASS fixed |
| headless proof (recompiled) | PASS, identical to the recorded output |
| English ↔ Yiddish store | schema opens both ways; rows fail to decode (enum raw values) |
| adversarial P1–P7 | §1 table |
| mutants | patch 1 hunk 2: passes wrongly; patch 3: hidden only by the PROGRESS counts; patch 4: (a) caught, (b) accepted |

## Follow-ups

- FU-1: task 0100's `macro-argument` rule renames a member of a NON-model value inside `#Predicate` by its
  lexicon English (pre-existing, base does the same): `$0.טיטל` of a struct becomes `.title`.
- FU-2: a persisted member inside `#if` in a model (D-0183 point 10): presumably the same abort as F1; give it the
  same `#error` or handle it.
- FU-3: `#Unique`/`#Index` — the library has no Yiddish macro; when it does, `readBySwiftData` must also accept
  `MacroExpansionDeclSyntax`.
- FU-4: `@Relationship(inverse:)` alone is not recognised by the macro table (task 0227's domain).
- FU-5: F2 (qualified nested model in a key path).
- FU-6: D-0179 item 3's reason restated (schema shared, data not) for the user's L1 decision.
- FU-7: a property whose ASCII name equals a `PersistentModel` member (`modelContext`, `persistentModelID`, `id`
  …) is not guarded against (not run).

VERDICT: APPROVE WITH CHANGES (implementation: F1's diff, which also carries F3)
PATCH 1 (T0214_1 helper): APPROVE WITH CHANGES (second hunk: `!$0.hasSuffix("{")`)
PATCH 2 (T0227_2): APPROVE (optional tightening in §3)
PATCH 3 (fallbacks.py model-name): APPROVE WITH CHANGES (task must be 0214; a row must name a model or forwarded property)
PATCH 4 (known-differences FORWARDER): APPROVE (optional kind guard in §3)
