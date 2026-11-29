# W08 test plan

For the test writer. For each acceptance criterion W08.1–W08.4 it says which tests prove it:
**locked Swift tests** (fixtures only: they never read the real `lexicon/`, `bibliotek/`, the SDK,
`.mode-a/`, or the network, and never run `xcrun`) and **script checks**
`scripts/checks/W08.N.sh` (which run the real `gikh` on real builds). The behaviour is specified
in [`tooling.md`](tooling.md) (cited as TL §N) and in the doc comments of
`Sources/GikhCore/{SymbolResolution,Scan,Audit,LexiconTools}.swift`. Tests use Swift Testing
(D-0008); suites are named `W08_1_…` to `W08_4_…` so that `swift test --filter '\.W08_N_'`
selects them.

**Every Yiddish word in this plan and its fixtures is a placeholder** for testing only.

**Every fixture below was produced or checked before it was written down** (design report §2):
the two index dumps are real `libIndexStore` output for real builds (E7, E9); the symbol graphs
are real `swift-symbolgraph-extract` output trimmed to the USRs used; every expected output was
produced by the reference implementation `evidence/W08/reference/scanref.py` from the rules of
TL §3–§4, twice, byte-identical; the lexicon fixtures pass `gikh lexicon --check`; the project
dictionaries and the expected `--add` results load with `ProjectDictionary.load`, and the three
collisions were produced by `NameMap(entries:)` (the real W02 code); the expected `--suggest`
lexicon loads with no conflict.

---

## 0. Ground rules

1. **Escapes.** Fixtures contain Hebrew letters, ״ (U+05F4) and ־ (U+05BE) only, written
   literally; no invisible character, pointed letter or presentation form. **Never write `\u`
   followed by four hex digits without braces in any file**: the agent file tools replace that
   sequence with the literal character. After writing each file, `grep -c '\\u[0-9A-F]'` must find
   nothing.
2. **Compare bytes.** Every expected output is compared as UTF-8 bytes
   (`Array(a.utf8) == Array(b.utf8)`), never with `String ==` (canonical equivalence).
3. **Fixtures** live under `Tests/Fixtures/W08/`. They are delivered ready-made in
   `evidence/W08/fixtures/` (50 files); copy them with
   `mkdir -p Tests/Fixtures/W08 && cp -R evidence/W08/fixtures/. Tests/Fixtures/W08/` and check
   them with `(cd Tests/Fixtures/W08 && shasum -a 256 -c ../../../evidence/W08/fixtures.sha256)`.
   The `.swift` files there are data (D-0011), never compiled by the root package; the nested
   `scan/NoteTool/Package.swift` is the fixture project's manifest and is not part of the root
   package. Find fixtures with
   `URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../Fixtures/W08/…")`.
4. **Labels.** `SourceText` labels are the bare file names (`"manifest.yaml"`,
   `"לעקסיקאן.yaml"`), so locations in messages are `לעקסיקאן.yaml:9`.
5. **Loading fixture dictionaries** uses the W07 loaders: `BibliotekConfig.load`,
   `BibliotekManifest.load`, `BibliotekSelection.load`, `MacroSelectorDictionary.load`; lexicons
   with `Lexicon.load(canonical:suggested:candidates:)`. W08's tests run after W07 is
   implemented.
6. **Script checks** build with `swift build -Xswiftc -warnings-as-errors`, use the `gikh`
   binary (`$(swift build --show-bin-path)/gikh`), work on copies in a `mktemp -d` directory
   removed on exit, print one line saying what passed, and a reason on failure (as `W02.10.sh`).

---

## 1. The fixtures (`Tests/Fixtures/W08/`)

| Path | What |
|---|---|
| `scan/NoteTool/` | a SwiftPM executable package, one Mode A file `Sources/NoteTool/NoteTool.swift` (below) |
| `scan/index-dump.tsv` | the index dump (TL §3.2.3) of `swift build --enable-index-store` of `NoteTool`, project units only, paths relative to `NoteTool/` (52 occurrences) |
| `scan/symbolgraphs/{Swift,Foundation}.symbols.json` | the SDK 27.2 symbol graphs of Swift and Foundation, trimmed to the 26 USRs the dump uses, with their `requirementOf` relationships |
| `scan/config.yaml`, `scan/manifest.yaml`, `scan/selection.yaml`, `scan/macros-and-selectors.yaml`, `scan/lexicon/` | the dictionaries the scan compares with (below) |
| `scan/expected.table.txt`, `scan/expected.yaml`, `scan/expected.diff` | W08.1 goldens, index resolution |
| `scan/expected-syntactic.table.txt`, `scan/expected-syntactic.yaml` | W08.1 goldens, syntactic resolution |
| `audit/index-dump.tsv`, `audit/symbolgraphs/`, `audit/modec-files.tsv`, `audit/modec/main.swift`, `audit/wrapper/Wrap.swift`, `audit/config.yaml`, `audit/manifest.yaml`, `audit/macros-and-selectors.yaml`, `audit/expected.txt` | W08.3: a hand-made Mode C build of a client of a one-file wrapper module `_פרוב` |
| `lexicon/add/…` | W08.2 `--add`: fixture lexicon, project dictionaries, expected results |
| `lexicon/scan/src/…` | W08.2 `--scan`: `.gikh` files |
| `lexicon/suggest/…` | W08.2 `--suggest`: fixture lexicon, dictionary 4, a scan YAML, expected results |
| `apps/cli/anchors.txt`, `apps/swiftui/anchors.txt` | W08.1 script: symbols the real scans must list (from E8) |

### 1.1 `scan/NoteTool/Sources/NoteTool/NoteTool.swift`

```swift
import Foundation

struct Note: Codable, CustomStringConvertible {
    var title: String
    var created: Date

    var description: String {
        title.uppercased()
    }
}

@main
struct NoteTool {
    static func main() throws {
        let manager = FileManager.default
        let url = URL(fileURLWithPath: "/tmp/notes.json")
        let note = Note(title: "first note", created: Date())
        let data = try JSONEncoder().encode([note])
        try data.write(to: url)
        let words = note.title.split(separator: " ").map { String($0) }
        print(manager.fileExists(atPath: url.path), words.count, terminator: "\n")
    }
}
```

It covers: a Swift type, a Foundation struct, an Objective-C class and class property
(`FileManager.default`, USR `c:objc(cs)NSFileManager(cpy)defaultManager`), Objective-C and Swift
methods, initializers with and without labels, an extension member declared on a protocol
(`Collection.map`), a defaulted-label declaration (`write(to:options:)`), a variadic function,
a protocol requirement implemented by the project (`description`), implicit uses that must not
appear (`Decodable`/`Encodable` from `Codable`, `init(arrayLiteral:)`, string interpolation).

### 1.2 `scan/manifest.yaml` (BG §9.1)

```yaml
# GENERATED by `gikh bridge --generate`. Do not edit.
format: 1
sdkVersion: "fixture"
inputs:
  - "usr/lib/swift/Swift.swiftmodule/arm64e-apple-macos.swiftinterface"
  - "clang:Foundation"
modules:
  - {english: "Swift", yiddish: "״סוויפט", compiled: "_סוויפט", reexports: []}
  - {english: "Foundation", yiddish: "״יסוד", compiled: "_יסוד", reexports: ["Swift"]}
umbrella: "ביבליאטעק"
fallbackTasks:
  - {class: requirement, task: "0901"}
  - {class: variadic, task: "0902"}
  - {class: untranslated, task: "0903"}
entries:
  - {namespace: "Foundation", english: "Date", yiddish: "״דאטע", kind: type, generic: false}
  - {namespace: "Foundation", english: "FileManager", yiddish: "״טעקע־פארוואלטער", kind: type, generic: false}
  - {namespace: "Foundation", english: "URL", yiddish: "ור״ל", kind: type, generic: false}
  - {namespace: "Foundation.FileManager", english: "default", yiddish: "גרונטיק", kind: var}
  - {namespace: "Foundation.FileManager", english: "fileExists(atPath:)", yiddish: "טעקע־עקזיסטירט(ביי־וועג:)", kind: func}
  - {namespace: "Foundation.URL", english: "path", yiddish: "וועג", kind: var}
  - {namespace: "Swift", english: "String", yiddish: "״שטריקל", kind: type, generic: false}
  - {namespace: "Swift.Collection", english: "map(_:)", yiddish: "מאפע(_:)", kind: func}
  - {namespace: "Swift.CustomStringConvertible", english: "description", yiddish: "באשרייבונג", kind: var, fallback: [requirement]}
  - {namespace: "Swift.String", english: "uppercased()", yiddish: "גרויסע־אותיות()", kind: func}
unwrapped:
  - {namespace: "Foundation.Date", english: "init()", reason: no-rename-needed}
  - {namespace: "Foundation.JSONEncoder", english: "encode(_:)", reason: missing-words, fallback: untranslated, words: ["encode"]}
  - {namespace: "Foundation.URL", english: "init(fileURLWithPath:)", reason: missing-words, fallback: untranslated, words: ["file", "with"]}
  - {namespace: "Swift", english: "print(_:separator:terminator:)", reason: variadic, fallback: variadic}
```

`config.yaml` has the groups Swift (`Swift, _Concurrency, _StringProcessing`) and Foundation
(`Foundation, CoreFoundation`) and the three fallback tasks above; `selection.yaml` lists 15
symbols, including `Foundation.URL lastPathComponent`, which the project does not use;
`macros-and-selectors.yaml` is empty; the lexicon has the suggested words `string`, `count`,
`to`, `empty` only (so most words are missing).

### 1.3 `scan/expected.table.txt` (the W08.1 table golden)

```
gikh scan: NoteTool: 22 symbols, 11 covered, 11 untranslated (resolution: index)

Foundation: 7 covered, 5 untranslated
covered       Foundation                     Date                                                   type  2  wrapped
covered       Foundation                     FileManager                                            type  1  wrapped
untranslated  Foundation                     JSONEncoder                                            type  1  not-selected; words: JSON, encoder
covered       Foundation                     URL                                                    type  1  wrapped
untranslated  Foundation.Data                write(to:options:)                                     func  1  not-selected; words: write, options
covered       Foundation.Date                init()                                                 init  1  no-rename-needed
covered       Foundation.FileManager         default                                                var   1  wrapped
covered       Foundation.FileManager         fileExists(atPath:)                                    func  1  wrapped
untranslated  Foundation.JSONEncoder         encode(_:)                                             func  1  missing-words; fallback: untranslated; words: encode
untranslated  Foundation.JSONEncoder         init()                                                 init  1  not-selected
untranslated  Foundation.URL                 init(fileURLWithPath:)                                 init  1  missing-words; fallback: untranslated; words: file, with
covered       Foundation.URL                 path                                                   var   1  wrapped

Swift: 4 covered, 6 untranslated
untranslated  Swift                          Codable                                                type  1  not-selected; words: codable
untranslated  Swift                          CustomStringConvertible                                type  1  not-selected; words: custom, convertible
covered       Swift                          String                                                 type  3  wrapped
untranslated  Swift                          print(_:separator:terminator:)                         func  1  variadic; fallback: variadic
untranslated  Swift.Array                    count                                                  var   1  not-selected
covered       Swift.Collection               map(_:)                                                func  1  wrapped
untranslated  Swift.Collection               split(separator:maxSplits:omittingEmptySubsequences:)  func  1  not-selected; words: split, separator, max, splits, omitting, subsequences
covered       Swift.CustomStringConvertible  description                                            var   1  wrapped; fallback: requirement; implements: requirement
untranslated  Swift.String                   init(_:)                                               init  1  not-selected
covered       Swift.String                   uppercased()                                           func  1  wrapped
```

`expected.yaml` is the same report as a selection file with comments (TL §3.6.2; 22 item lines);
`expected.diff`:

```
--- selection.yaml
+++ gikh scan: NoteTool
+  - {namespace: Foundation, english: "JSONEncoder"}
+  - {namespace: Foundation.Data, english: "write(to:options:)"}
+  - {namespace: Foundation.JSONEncoder, english: "init()"}
-  - {namespace: Foundation.URL, english: "lastPathComponent"}
+  - {namespace: Swift, english: "Codable"}
+  - {namespace: Swift, english: "CustomStringConvertible"}
+  - {namespace: Swift.Array, english: "count"}
+  - {namespace: Swift.Collection, english: "split(separator:maxSplits:omittingEmptySubsequences:)"}
+  - {namespace: Swift.String, english: "init(_:)"}
```

### 1.4 `audit/` (W08.3)

`wrapper/Wrap.swift` (module `_פרוב`: a `typealias ״אדרעס = Foundation.URL` and a forwarding
property `וועג` for `path`) and `modec/main.swift`:

```swift
#sourceLocation(file: "/fixture/Sources/main.gikh", line: 1)
import _פרוב
let אדרעס = ״אדרעס(fileURLWithPath: "/tmp/x")
print(אדרעס.וועג, אדרעס.lastPathComponent)
```

were compiled with `swiftc -index-store-path` (E9) and dumped with paths relative to the build
directory (`wrapper/Wrap.swift`, `modec/main.swift`). `modec-files.tsv` is the one line
`modec/main.swift<TAB>Sources/main.gikh`. The manifest has module `Foundation`/`״פרוב`/`_פרוב`,
entries `Foundation URL` and `Foundation.URL path`, unwrapped `Foundation.URL lastPathComponent`
(missing-words, task 0903) and `Swift print(_:separator:terminator:)` (variadic, task 0902).
`expected.txt`:

```
gikh audit: fixture: 3 symbols used in English in Mode C: 2 fallback, 0 wrapped, 1 uncovered

uncovered  Foundation.URL  init(fileURLWithPath:)          init  1  Sources/main.gikh:2  not-selected
fallback   Foundation.URL  lastPathComponent               var   1  Sources/main.gikh:3  missing-words; fallback: untranslated (task 0903)
fallback   Swift           print(_:separator:terminator:)  func  1  Sources/main.gikh:3  variadic; fallback: variadic (task 0902)
```

The wrapper's own symbols (`״אדרעס`, `וועג`, and `path` and `String` used inside the wrapper)
and the project's variable `אדרעס` do not appear.

### 1.5 `lexicon/add/`

`lexicon/` (canonical empty; suggested: `trip` רייזע, `store` קראם, `add` צולייגן, `insert`
אריינלייגן, `count` צאל, `big` גרויסע, `letters` אותיות), `project/לעקסיקאן.yaml`:

```yaml
# Project dictionary of the W08 fixture project. Every Yiddish word is a placeholder.
format: 1
names:
  - namespace: ReiseApp
    english: TripStore
    yiddish: ״רייזע־קראם
    note: The app's store of trips.

  - namespace: ReiseApp.TripStore
    english: "add(trip:)"
    yiddish: "צולייגן(רייזע:)"
```

`project/empty-names.yaml` (`# Project dictionary with no names yet.` / `format: 1` /
`names: []`), and the expected results `expected-added.yaml` (the file above followed by
`\n  - namespace: ReiseApp.TripStore\n    english: "count"\n    yiddish: "צאל"\n`),
`expected-empty-names.yaml`, `expected-new-file.yaml` (`format: 1\nnames:\n` + the item).

### 1.6 `lexicon/scan/src/`

`a.gikh`, `sub/b.gikh`, `sub/c.gikh`, `.hidden/e.gikh` (skipped: dot directory), `f.swift`
(skipped: not `.gikh`). `b.gikh`:

```
func main() {
    לאז x = URL(fileURLWithPath: "/tmp")
    print(x.path, ״שטריקל(foo־זיצונג)) /* a block comment with Latin */
    לאז ז = #/[a-z]+/#
}
```

Expected output of `gikh lexicon --scan src` (run in `lexicon/scan/`):

```
src/a.gikh:5:16: uppercased
src/sub/b.gikh:1:1: func
src/sub/b.gikh:1:6: main
src/sub/b.gikh:2:9: x
src/sub/b.gikh:2:13: URL
src/sub/b.gikh:2:17: fileURLWithPath
src/sub/b.gikh:3:5: print
src/sub/b.gikh:3:11: x
src/sub/b.gikh:3:13: path
src/sub/b.gikh:3:27: foo־זיצונג
10 untranslated names (9 distinct) in 2 of 3 files
```

(`a.gikh` has Latin only in a string and a `// TODO:` comment besides `uppercased`; `c.gikh` none;
the regex literal and the block comment are not looked at.) The result does not depend on the
keyword table: no Yiddish keyword contains a Latin letter.

### 1.7 `lexicon/suggest/`

`lexicon/canonical.yaml` (one entry, `func`; SHA-256
`1657b762f503d45eb912ab502d40c1e6c0b1dfcf941f05623b3b628452f160c2`), `lexicon/suggested.yaml`
(`string` שטריקל), `lexicon/candidates.yaml` (`entries: []`), `common-words.yaml` (proposals:
`encode` → קאדירן, פארשליסלען; `file` → טעקע; `string` → שנור), `scan.yaml` (a scan YAML whose
`words:` lists are `encode`, `file, with`, `string`), and the expected `expected-suggested.yaml`,
`expected-candidates.yaml`, `expected-output.txt`:

```
suggested: encode = קאדירן (candidates: 2)
suggested: file = טעקע (candidates: 1)
known: string
no proposal: with
2 suggested, 3 candidates, 1 known, 1 without a proposal
```

---

## 2. W08.1 — `gikh scan`: covered and untranslated symbols, grouped by module, three formats

### 2.1 Swift tests

- **`W08_1_IndexDump`**: `IndexDump.parse` of `scan/index-dump.tsv` gives 52 occurrences; the one
  at line 15, column 35 has name `default`, USR `c:objc(cs)NSFileManager(cpy)defaultManager`,
  kind 20, roles raw value 65548 (contains `.reference`, not `.implicit`), one relation (65536,
  `s:8NoteToolAAV4mainyyKFZ`). `IndexDump.text(of:)` of the parsed occurrences equals the file
  byte for byte. Malformed input (a line with nine fields; a header other than
  `# index-dump 1`; a non-integer line) throws `.malformedIndexDump` with that line number.
- **`W08_1_SymbolTable`**: `SymbolGraphTable(graphs:)` of the two fixture graphs (sorted by file
  name): `c:objc(cs)NSFileManager(cpy)defaultManager` → module Foundation, path
  `["FileManager", "default"]`, kind `swift.type.property`;
  `s:s23CustomStringConvertibleP11descriptionSSvp` has `isRequirement == true`;
  `s:SS10uppercasedSSyF` has extended module `Swift`. Two graphs listing one USR: the first wins.
- **`W08_1_Resolve`**: `IndexResolution.resolve` (project files = relative paths without a `.`
  component; excluded = `declaredUSRs` + the project-module prefix rule, TL §3.3) gives exactly
  the 22 (namespace, signature, kind, uses) of §1.3 in §3.5.4 order; `Swift.CustomStringConvertible
  description` has contexts `[.requirement]`; nothing with name `Decodable`, `Encodable`,
  `init(arrayLiteral:)`, `appendLiteral(_:)`, `getter:…` or a project name (`Note`, `title`)
  appears.
- **`W08_1_Formats`**: `ScanReport.build(label: "NoteTool", …)` with the fixture dictionaries
  and lexicon; `tableText`, `yamlText`, `diffText(selection:selectionLabel: "selection.yaml")`
  equal `expected.table.txt`, `expected.yaml`, `expected.diff` byte for byte. `yamlText` loads
  with `BibliotekSelection.load` and has 22 symbols. A report with no symbols: table is the
  first line only, YAML has `symbols: []`.
- **`W08_1_Syntactic`**: `SyntacticResolution(sources: [NoteTool.swift as
  "Sources/NoteTool/NoteTool.swift"]).resolve()` + `build` give `expected-syntactic.table.txt`
  and `expected-syntactic.yaml` byte for byte (21 symbols in group `?`, `symbols: []`).
- **`W08_1_Words`**: `ScanWords.missingWords` with the fixture lexicon:
  `split(separator:maxSplits:omittingEmptySubsequences:)` → split, separator, max, splits,
  omitting, subsequences; `JSONEncoder` → JSON, encoder; `init(_:)` → none; `write(to:options:)`
  → write, options. `ScanWords.words(inScanYAML:)` of `lexicon/suggest/scan.yaml` → encode, file,
  with, string.
- **`W08_1_Merge`**: merging the NoteTool report with itself doubles every USES value and keeps
  22 rows; the label is `NoteTool, NoteTool`.

### 2.2 Script check `W08.1.sh` (the five real example apps)

Per app *a* in `cli swiftui charts swiftdata viewer`:

1. **Mode A source.** `.mode-a/<a>/` (gitignored). If absent: from W09x.3 on, regenerate it with
   `gikh to-english` of the committed `.gikh` sources into the temp dir (the W09x.3 procedure);
   before W09x.3 exists the check FAILs with `no Mode A source for <a>`.
2. **Pinned sources.** The SHA-256 of every file under the app's `Sources/` (and `Harness/`,
   `Support/` where they exist), sorted by path, must equal `Tests/Fixtures/W08/apps/<a>/sources.sha256`;
   else FAIL `Mode A sources of <a> changed since the goldens were made: regenerate them
   (scripts/w08-goldens.sh) in a reviewed lock change`.
3. **Build.** Copy the app into `<tmp>/<a>` (the copy's directory name is the label),
   `xcodegen generate` if there is a `project.yml` and no `.xcodeproj`, then
   `xcodebuild -project … -scheme <scheme> -configuration Debug -derivedDataPath <tmp>/dd-<a>
   build CODE_SIGNING_ALLOWED=NO` (nothing is launched).
4. **SDK pinned.** The SDK version (BG §9.1) must equal the `sdkVersion` of the pinned
   `apps/<a>/manifest.yaml`; else FAIL `SDK changed: regenerate the W08.1 goldens`.
5. **Scan, three formats**, with the pinned inputs:
   `gikh scan <tmp>/<a> --built <tmp>/dd-<a> --config apps/<a>/config.yaml --manifest
   apps/<a>/manifest.yaml --macros apps/<a>/macros-and-selectors.yaml --selection
   apps/<a>/selection.yaml --lexicon apps/<a>/lexicon --cache <tmp>/cache --format F` for
   F = table, yaml, diff; each output equals `apps/<a>/scan.F` byte for byte (`scan.table.txt`,
   `scan.yaml`, `scan.diff`).
6. **Anchors** (cli and swiftui): every line `<namespace> <signature>` of `apps/<a>/anchors.txt`
   is a row of the table output (status ignored). These anchors were taken from the experiment
   scans (E8), independently of the implementation.
7. **The YAML is a selection**: with the YAML output saved as `<tmp>/sel.yaml`, the same scan
   with `--format diff --selection <tmp>/sel.yaml` prints only its two header lines (the YAML
   loads as a selection and lists exactly the selectable symbols). And `gikh to-hybrid` of one
   committed `.gikh` file exits 0 (smoke check, TL §6).

**Goldens are generated at implementation time**, once, by a new script `scripts/w08-goldens.sh`
that does steps 1, 3 and 5 against the then-current `bibliotek/config.yaml`,
`bibliotek/manifest.yaml`, `bibliotek/macros-and-selectors.yaml`, `bibliotek/selection.yaml` and
`lexicon/`, and stores in `Tests/Fixtures/W08/apps/<a>/`: copies of those inputs (`config.yaml`,
`manifest.yaml`, `macros-and-selectors.yaml`, `selection.yaml`, `lexicon/{canonical,suggested,candidates}.yaml`),
`sources.sha256`, and the outputs `scan.table.txt`, `scan.yaml`, `scan.diff`. Pinning the inputs
makes the goldens independent of later translation and ביבליאטעק work. **Before locking**, a
reviewer compares each app's `scan.table.txt` with `evidence/W08/experiments/<a>-scan.table.txt`
(where present) and with the hand-written `evidence/W09/<a>/SYMBOLS.md`, and records the
differences in the lock commit (report §2.3 explains the expected ones). Then the test writer
locks `apps/` with the other fixtures. Changing a golden later is a reviewed lock change.

---

## 3. W08.2 — `gikh lexicon --add`, `--scan`, `--suggest`

### 3.1 Swift tests

- **`W08_2_Append`** (`YAMLAppend`): appending one item to `names` of `לעקסיקאן.yaml` gives
  `expected-added.yaml`; to `empty-names.yaml` gives `expected-empty-names.yaml` (`names: []` →
  `names:`, no blank line before the first item); a text without a final `\n` gets one first; a
  file whose last top-level key is not the list (`names:` then `other: 1`) throws
  `.listNotLast(key: "names")`; `quoted("a\"b\\c")` is `"a\"b\\c"` with the two escapes.
- **`W08_2_Add`** (`ProjectNameAddition.parse` + `ProjectDictionaryEditor.add`, with the fixture
  lexicon, `existing` = `project/לעקסיקאן.yaml` labelled `לעקסיקאן.yaml`, `fileLabel:
  "לעקסיקאן.yaml"`, and `otherDictionaries` = one entry `DictionaryEntry(dictionary: .bibliotek,
  namespace: Namespace("Swift.String"), english: uppercased(), yiddish: גרויסע־אותיות(), location:
  nil)`):

  | `<english>` `<yiddish>` | Result (`message` exactly) |
  |---|---|
  | `ReiseApp.TripStore.count` `צאל` | returns `expected-added.yaml` |
  | `ReiseApp.TripStore.insert(trip:)` `צולייגן(רייזע:)` | `collision in ReiseApp.TripStore: insert(trip:) = צולייגן(רייזע:) has the Yiddish signature of add(trip:) = צולייגן(רייזע:) in לעקסיקאן.yaml:9` |
  | `ReiseApp.TripStore.add(trip:)` `אריינלייגן(רייזע:)` | `collision in ReiseApp.TripStore: add(trip:) is already mapped to צולייגן(רייזע:) in לעקסיקאן.yaml:9` |
  | `Swift.String.shout()` `גרויסע־אותיות()` | `collision in Swift.String: shout() = גרויסע־אותיות() has the Yiddish signature of uppercased() = גרויסע־אותיות() in ביבליאטעק (dictionary 2)` |
  | `ReiseApp.TripStore.remove(trip:)` `אוועקנעמען(רייזע:)` | `אוועקנעמען(רייזע:) uses words in neither canonical nor suggested: אוועקנעמען` |
  | `count` `צאל` | `count is not qualified: write <namespace>.<signature>` |
  | `ReiseApp.TripStore.add(trip:)` `צאל` | `the signatures differ in shape: add(trip:) / צאל` |

  With `existing: nil`, the first row returns `expected-new-file.yaml`; with `existing` =
  `empty-names.yaml`, `expected-empty-names.yaml`. The same Yiddish signature in another
  namespace (`ReiseApp.Other.add(trip:)` `צולייגן(רייזע:)`) is accepted.
- **`W08_2_Scan`** (`UntranslatedNameScanner.scan` with a keyword table built in the test,
  `KeywordTable(rows:)` with `import` אימפארט, `let` לאז, `func` פונקציע, `return` צוריק): for
  each of `a.gikh`, `sub/b.gikh`, `sub/c.gikh` (file labels `src/a.gikh`, …) the names and
  positions of §1.6; `summary(…, fileCount: 3)` is the last line of §1.6. `isLatinLetter`: true
  for `a`, `Z`, `é` (U+00E9), `ł` (U+0142); false for `א`, `־`, `1`, `_`.
- **`W08_2_CommonWords`**: `CommonWords.load(common-words.yaml)` has 3 words, `encode` with 2
  proposals in file order; a proposal with `origin: martian` fails with
  `.invalidValue(…, key: "origin", problem: .unknownOrigin("martian"))`; a second `encode` item
  fails with `.duplicateSense`.
- **`W08_2_Suggest`** (`LexiconSuggester.plan` with words `ScanWords.words(inScanYAML: scan.yaml)`,
  the three fixture tier texts and dictionary 4): `suggestedText` == `expected-suggested.yaml`,
  `candidatesText` == `expected-candidates.yaml`; the outcome lines and `summary` are
  `expected-output.txt`; **the canonical text passed in is byte-identical afterwards, and
  `SuggestionPlan` has no canonical member** (the test reads `canonical.yaml` again and compares
  its SHA-256 with `1657b762…c2`); `Lexicon.load` of (canonical, new suggested, new candidates)
  has 4 entries, 3 candidates and no conflict.

### 3.2 Script check `W08.2.sh`

In a temp copy of `Tests/Fixtures/W08/lexicon/`:

1. `gikh lexicon --add ReiseApp.TripStore.count צאל --project add/project --lexicon add/lexicon
   --manifest <empty manifest> --macros <empty dictionary 5>` exits 0 and the file equals
   `add/expected-added.yaml`; then `gikh lexicon --add ReiseApp.TripStore.insert(trip:)
   'צולייגן(רייזע:)' …` exits 1, prints exactly `gikh: lexicon --add: collision in
   ReiseApp.TripStore: insert(trip:) = צולייגן(רייזע:) has the Yiddish signature of add(trip:) =
   צולייגן(רייזע:) in add/project/לעקסיקאן.yaml:9` to standard error (the CLI's file label is the
   path as given), and leaves the file unchanged.
2. `(cd scan && gikh lexicon --scan src)` prints §1.6's output exactly and exits 1;
   `gikh lexicon --scan scan/src/sub/c.gikh` prints `0 untranslated names (0 distinct) in 0 of 1
   files` and exits 0.
3. `shasum -a 256 suggest/lexicon/canonical.yaml` → `1657b762…`; `gikh lexicon --suggest
   --from-scan suggest/scan.yaml --lexicon suggest/lexicon --common-words
   suggest/common-words.yaml` prints `expected-output.txt` and exits 0; suggested and candidates
   equal the expected files; **canonical's SHA-256 is unchanged** (and its mtime too). Running
   the same command again prints `known: encode`, `known: file`, `known: string`,
   `no proposal: with` and changes nothing.
4. On the real repository: `cp lexicon/canonical.yaml` aside, run `gikh lexicon --suggest
   --lexicon <temp copy of lexicon/>` (default words from the real manifest), and check the temp
   copy's canonical is byte-identical (the real `lexicon/` is never written by the check).

---

## 4. W08.3 — `gikh audit --compiled` lists what ביבליאטעק doesn't cover

### 4.1 Swift test `W08_3_Audit`

`AuditReport.build(label: "fixture", occurrences: IndexDump.parse(audit/index-dump.tsv),
modeCFiles: ["modec/main.swift": "Sources/main.gikh"], table: <audit graphs>, config:,
manifest:, macros: [])`: `text` equals `audit/expected.txt` byte for byte; `hasUncovered` is
true. With the manifest's unwrapped `lastPathComponent` removed, that row becomes `uncovered …
not-selected`. With `modeCFiles` empty, the report is the first line only with all counts 0.

### 4.2 Script check `W08.3.sh`

A real Gikh build. Fixture package `Tests/Fixtures/W08/audit-build/` (written by the test writer
at lock time, as the W04 build fixtures are):

- `Package.swift`: tools 6.4, macOS 27; a target `״פרוב` (path `Sources/״פרוב`, the file
  `audit/wrapper/Wrap.swift` copied as `Sources/״פרוב/Wrap.swift`); an executable target
  `קליענט` depending on it, with the root package's `GikhPlugin` (path dependency `../../../..`).
- `Sources/קליענט/main.gikh`: the Mode B of `audit/modec/main.swift` without its first line —
  `import` and `let` written with their canonical Yiddish keywords, the rest as written — in
  `gikh fmt` form (run `gikh fmt` on it when writing; check bytes with `xxd`).

The check copies it to `<tmp>/audit-build`, runs `swift build --enable-index-store` there, then

```
gikh audit --compiled <tmp>/audit-build/.build --project <tmp>/audit-build \
    --config Tests/Fixtures/W08/audit/config.yaml --manifest Tests/Fixtures/W08/audit/manifest.yaml \
    --macros Tests/Fixtures/W08/audit/macros-and-selectors.yaml --cache <tmp>/cache
```

and requires:

1. exit 1, and standard output equal to `audit/expected.txt` with `fixture` replaced by
   `audit-build` and `Sources/main.gikh` by `Sources/קליענט/main.gikh` (columns re-padded: the
   FIRST column is wider; compare after re-padding, or keep the expected text for this check in
   `audit-build/expected.txt`, written by the test writer from the rules of TL §4.4);
2. with a copy of the manifest that also has the entry
   `{namespace: "Foundation.URL", english: "init(fileURLWithPath:)", yiddish: "(טעקע־וועג:)", kind: init}`
   (between the `URL` and `path` entries): exit 0 and the first line
   `gikh audit: audit-build: 3 symbols used in English in Mode C: 2 fallback, 1 wrapped, 0 uncovered`
   (the build still writes the English label, so the symbol is `wrapped`: an A→B gap, not a
   ביבליאטעק gap);
3. `--compiled` on a directory with no index store: exit 2.

---

## 5. W08.4 — `gikh bridge --generate` reproduces the committed ביבליאטעק byte for byte

Script check only (`W08.4.sh`; the generator's determinism is tested in W07's suites):

1. `gikh bridge --generate --check` exits 0 (BG §14: compares every generated file in memory
   with the committed one and names any that differ).
2. The same with `LC_ALL=he_IL.UTF-8 TZ=Pacific/Kiritimati` and from a copy of the repository at
   a different absolute path (`git worktree`-free: `cp -R` of the tracked files into the temp
   dir, then run there): exit 0. This catches locale-dependent sorting, time stamps and absolute
   paths.
3. `git status --porcelain -- Sources/ביבליאָטעק bibliotek Sources/GikhCore/Generated` (or the jj
   equivalent) is empty afterwards: `--check` wrote nothing.

---

## 6. What the test writer must know

- W08's Swift tests depend on W07's loaders (`BibliotekManifest.load`, `BibliotekConfig.load`,
  `BibliotekSelection.load`, `MacroSelectorDictionary.load`) and W02's. Lock them when W08 is
  next (D-0034).
- The index dumps contain non-ASCII (Hebrew) module and symbol names; read them as UTF-8.
- Columns in the dumps are the index's (UTF-8 based); W08 never prints them, only lines.
- `scan/expected.yaml` and `expected-syntactic.yaml` end with `\n` after the last comment line.
- The script checks need Xcode 27.2's toolchain (`libIndexStore.dylib`,
  `swift-symbolgraph-extract`) and `xcodegen`; W08.1 takes minutes (five `xcodebuild`s and the
  first symbol-graph extraction, ~35 s).
