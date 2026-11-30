# Task 0104: tests first, and a decision on how `gikh compile` finds ביבליאָטעק

Author: tests-0104 (claude-opus-5-5), 2026-11-30. Workspace `.worktrees/t0104`; scratch
`/Users/yankee/.claude/jobs/7b2fa5e1/tmp/tests-0104/` (`repo/` is the prototype copy, `repo3/` an
unmodified copy of the workspace, `exp/` the experiments, `prototype.diff` the throwaway
implementation, 432 lines).

## 1. Decision proposal: where `gikh compile` gets the library

### What I measured (Swift 6.4.2, Xcode 27.2, SDK 27.2)

1. **Where things land.** After `swift build` (the whole root package, or only
   `swift build --product ביבליאָטעק`), the bin directory (`swift build --show-bin-path`, here
   `.build/out/Products/Debug`) holds:
   - the 12 wrapper modules plus the umbrella as `<compiled name>.swiftmodule` (`_גיך.swiftmodule` …
     `ביבליאָטעק.swiftmodule`);
   - `ArgumentParser.swiftmodule`;
   - one object per target (`״גיך.o` …);
   - **`libביבליאָטעק.a`**, a static archive of the 13 wrapper objects plus `ArgumentParser.o` and
     `ArgumentParserToolInfo.o` (`ar t`).

   That is also where `gikh` itself lands. `swift build --product gikh` alone (what W01.5 and
   W04.7 run) builds **none** of it. A library-only cold build takes 32 s (debug; packages
   already resolved). The full root build takes 107 s.
2. **Linking works with three arguments.** `swiftc -swift-version 6 main.swift
   _GikhImplicitImports.swift -I <bin> -L <bin> -lביבליאָטעק` compiles and links a Mode C program
   that uses the stdlib wrappers through the implicit import and `import _יסוד`.
   - The executable is 54 KB: the linker takes only what is used from the archive.
   - `gikh compile` takes about 2 s either way; linking adds nothing measurable.
   - The per-module language modes (D-0061; ten modules in mode 5) play no part on the client side:
     a Swift 6 client imports mode-5 modules without complaint.
3. **The hello programs build with the implicit import.** W01.5's `hello.gikh` and W04.7's hello
   (with its own `_פרוב_יסוד` wrapper after `--`) build and print the same output whether or not
   `@_exported import _גיך` and the library are added. No name collides.
4. **A lone copy of `gikh` runs anywhere.** It links only system libraries (`otool -L`), so an
   installed copy needs no files beside it to compile programs without wrapped names.
5. **Alternative E measured.** I made the `gikh` target depend on the `ביבליאָטעק` target in a
   scratch `Package.swift`. The wrapper modules and objects then land next to `gikh` on every
   `swift build --product gikh`, with this cost:
   - +~30 s on a cold `--product gikh`;
   - +3.2 MB in the `gikh` binary: the wrappers and ArgumentParser get linked into the tool;
   - **no** `libביבליאָטעק.a` (only the product build writes it), so `gikh compile` would have to
     link the 15 objects by name.

### Recommendation: B, a search next to the tool with an explicit override

`gikh compile <file.gikh> -o <exe> [--fallbacks <file>]... [--bibliotek <dir>] [-- <swiftc args>...]`

1. **The library directory.** It is `--bibliotek <dir>` when given. Otherwise it is the directory
   of the running `gikh` executable, with symlinks resolved.
2. **What "found" means.** The directory holds `ביבליאָטעק.swiftmodule` and `libביבליאָטעק.a`,
   named after the compiled manifest's `umbrella`.
3. **When found.**
   - `gikh compile` writes `_GikhImplicitImports.swift` into its temporary directory. It is the
     text `gikh implicit-imports` writes; share one function for it.
   - It passes `-I <dir> -L <dir> -lביבליאָטעק` before the caller's `--` arguments, as
     docs/b-to-c.md §8.2 already planned.
   - The implicit import is added **whenever the library is linked**, never by guessing whether
     the program uses a wrapped name. This is the same rule as the plugin's ("the target depends
     on the product"), with no name heuristics. Measurement 3 shows the hello programs are
     unaffected.
4. **`--bibliotek <dir>` without the library.** Exit 1 before compiling, with one line
   `gikh: --bibliotek <dir>: no built ביבליאָטעק there (no <file>); build it with 'swift build
   --product ביבליאָטעק' …`.
5. **Not found and no option.** Compile as today: no implicit import, no `-I`/`-L`. If the
   compiler fails, add one line after its rewritten diagnostics:
   `gikh: note: ביבליאָטעק is not linked: no built library next to gikh in <dir>; build it with
   'swift build --product ביבליאָטעק' in the Gikh package, or pass --bibliotek <dir>`.
   A successful compile prints no such line.
6. **An installed `gikh`.** An install puts the library's bin-directory files (the `.swiftmodule`
   directories and `libביבליאָטעק.a`) beside the executable, or the user passes `--bibliotek`.
   The modules carry no `.swiftinterface`, so they work only with the compiler that built them.
   Another compiler fails with its own "module compiled with Swift …" error, which passes through
   unchanged. A packaging task can add a second search location (`<gikh dir>/../lib/gikh`) later
   without changing this contract.

Why B:
- It is the only candidate under which "a one-file program that uses wrapped names compiles
  through `gikh compile`" holds with no extra flag after an ordinary `swift build`.
- It keeps the locked W01.5 and W04.7 passing whether or not the library was built.
- It costs nothing at compile time.
- What it gives up against the design's "always links" is only the case where the library was
  never built. That case gets a note naming the remedy.

### The alternatives and their costs

| | Option | Cost |
|---|---|---|
| A | `--bibliotek <dir>` only | Every Yiddish program needs the flag and a path the user must look up (`--show-bin-path`). It contradicts "links ביבליאטעק" in the design doc's tool table. It is the same code as B minus the search, and B includes it. |
| C | Build on demand into a cache | Needs the Gikh package sources and network access (swift-argument-parser), which an installed `gikh` does not have. It costs 32 s or more on the first compile. A cache under `TMPDIR` breaks W04.7's "TMPDIR empty" assertion, so it would have to live in `~/Library/Caches`, adding invalidation by manifest hash. |
| D | Only through a package | Contradicts the design ("single files: `gikh compile`") and fails the task's criterion. |
| E | `gikh` depends on the library target, plus B's search | "Always present" becomes true in the development layout: the design's "built as part of building Gikh". The cost is +30 s per cold `--product gikh` (every plugin build, every W01/W04 check), +3.2 MB of wrapper code inside the tool, and no `.a`, so the link needs an object list. It can be added on top of B later without changing B's tests (section C of W04.11 would then never be reached in the dev layout). |

### Which tests depend on the choice

- **Unit tests:** none. The lookup is CLI behaviour.
- **`scripts/checks/W04.11.sh` sections A and B:**
  - A covers next to the tool, through a symlink, the hello programs with the library linked, and
    error positions.
  - B covers explicit `--bibliotek`, valid and invalid.
  - Both hold under B and E. Under A, the A-section runs would need `--bibliotek "$BIN"` added
    (A1, A2, A3, A4).
- **W04.11 section C:**
  - It covers a lone `gikh` with no option: a program with wrapped names fails with the note, and
    hello still builds.
  - It is the only part specific to B. Under A it stays as written. Under C it would be replaced
    by a cache test. D removes the whole check.

## 2. What I wrote (tests first; nothing in `Sources/`)

### Unit tests: B→C fallback contexts of tasks 0093–0095

**Fixtures** (`Tests/Fixtures/T0104/`):
- `manifest.yaml` is a small manifest in exact BG §9.1 format: module `Kit`, three enums, an
  `Outcome` with payload cases, `View`/`TextView`/`Window` classes, `override` entries in two
  namespaces with one Yiddish signature, two enums sharing a Yiddish case name with different
  English, and two `variadic` unwrapped items.
- `override.gikh`/`.expected`, `enum-case-pattern.gikh`/`.expected` and
  `variadic.gikh`/`.expected` hold Mode B input and the exact Mode C code lines.
- The keyword table is W03's fixture table plus three placeholder keywords W03 lacks:
  איבערשרייב `override`, פארלאנגט `required`, ווילאנג `while`.

**Live tests** (they compile against today's API and fail until B→C implements the rules):
- `Tests/GikhCoreTests/T0104Support.swift`: helpers.
- `T0104_OverrideFallback.swift`: 8 tests.
- `T0104_EnumCasePatternFallback.swift`: 7 tests.

Each fixture test checks three things: the exact code lines, the `fallback` source-map entries
with exact positions, and that C→B gives Mode B back (compared after fmt's annotator, as W07_6
does). Further tests cover the negative cases: a manifest member without the context, references
and calls not renamed, a non-manifest qualifier, no manifest at all, and the program's own
declarations.

**Held test** `Tests/Fixtures/T0104/held/T0104_VariadicFallback.swift.txt` (7 tests). It needs
two new declarations, quoted exactly in its header:
- `ModeCDictionaries.variadics: [DictionaryEntry]`, a stored property with a default `[]`,
  added as the last `init` parameter so every existing call compiles;
- `BibliotekManifest.variadicEntries(converter: NameConverter) -> [DictionaryEntry]`.

Why the new API is needed: the manifest records an unwrapped variadic symbol with no Yiddish name
(`{namespace: "Swift", english: "print(_:separator:terminator:)", reason: variadic, fallback:
variadic}`). Mode B's `דרוקן(…, אָפּטײלער:)` comes from A→B translating `print` through the lexicon
(`print` → `דרוקן` is a suggested-tier word). So B→C cannot find it from dictionaries 1, 2 and 5
alone. The proposal: the CLI builds the Yiddish ↔ English table once from the compiled manifest
and the compiled lexicon with the same `NameConverter` A→B uses, and B→C receives it as data.

### Check `scripts/checks/W04.11.sh` (non-GUI, about 1 minute warm)

Fixture `Tests/Fixtures/W04/bibliotek-compile/` holds:
- `main.gikh`, the task's one-file program. It uses `״שטריקל`, `״גאַנץ`, `אָנהענגען`, `צאָל` and
  `איז־לײדיק` through the implicit import, `אימפּאָרט ״יסוד` with `״דאַטע()` and
  `צײַט־משך־זינט1970`, `דרוקן` with `אָפּטײלער:` (variadic), and a `switch` over an Optional with
  `.קײנס` / `.עפּעס(לאָז …)` (enum-case-pattern);
- `expected-output.txt`, the output of the same program written in English and compiled with
  swiftc;
- `error.gikh`, which has a type error on line 2.

All three come from `gikh to-yiddish` of English sources and pass `gikh verify`. The check builds
`--product gikh` and `--product ביבליאָטעק`, then runs:

| Step | What it requires |
|---|---|
| A1 | The program compiles next to the tool and prints the expected output. Nothing is left in the working directory or TMPDIR, and nothing beside the fixtures. |
| A2 | The same through a symlink to `gikh`. |
| A3 | W01.5's hello, and W04.7's hello with its own wrapper, build and run with the library linked. |
| A4 | The error is reported at `error.gikh:2:…: error:`; no line names `_GikhImplicitImports` or `main.swift`; nothing at `-o`. |
| B1 | A lone copy of `gikh` with `--bibliotek <bin>` builds the program. |
| B2 | `--bibliotek <empty dir>` exits 1 with a `gikh:` line naming the directory and `swift build --product ביבליאָטעק`; the compiler never runs; nothing at `-o`. |
| C1 | A lone `gikh` with no option fails on the program, with a `gikh:` line naming ביבליאָטעק, `swift build --product ביבליאָטעק` and `--bibliotek`. |
| C2 | A lone `gikh` with no option still builds hello as today and prints no `gikh:` line. |

## 3. The fallback rules the tests pin (for the implementer and DECISIONS.md)

All three apply to the Mode B text by scalars and write `fallback` source-map entries. Each
rewritten token is one entry, so C→B restores it.

**`override` (task 0093)**
- **What it applies to:** a `func`, a `var` with plain identifier bindings, or an `init`.
  - It must be declared directly in the member block of a `class` or `extension`, also inside
    `#if` clauses.
  - It must have the `override` modifier (an `init` may have `required` instead).
- **Yiddish signature:**
  - func: the base name plus each parameter's first name;
  - var: the name;
  - init: `(labels)`.
- **Candidates:** manifest entries of the same kind with the `override` context and that Yiddish
  signature.
- **Choice:**
  1. The candidate in the namespace of the class's first inherited type, when that type is a
     manifest type.
  2. Otherwise, the English signature every candidate shares. This covers inherited chains such
     as `NSText.alignment` overridden in a subclass of `NSTextView`, and extensions.
  3. Otherwise, none.
- **Skipped** when the file declares the same signature without `override`/`required`: that
  method is the program's own.
- **Rewrite:**
  - Write the English base name.
  - Write the English label for each parameter whose label differs, but only where the parameter
    has a separate internal name.
  - If any differing label has no internal name, the whole declaration stays Yiddish and the
    compiler reports it. Writing `label name` would add a token Mode B does not have.

**`enum-case-pattern` (task 0094)**
- **Where:** the patterns of `switch` cases, `if`/`guard`/`while case` conditions and `for case`.
- **What counts as a case reference:**
  - `.N` or `T.N`;
  - either of those as the callee of a payload pattern;
  - recursively inside tuples, payload arguments, and `let`/`var` binding patterns.
- **Lookup:**
  - `T.N` with T a manifest type (unique by Yiddish name): the case entry in T's namespace with
    the context.
  - `.N`: all case entries with the context and base name N, rewritten only when they share one
    English base name.
- **Skipped** when the file declares an enum case named N.
- **Scope:** only the base name. Payload labels and expressions outside patterns are left alone.

**`variadic` (task 0095)**
- **Matching:** a call `N(…)` matches module-level entries; `x.N(…)` matches member entries.
- **Labels:** each argument label must be one of the entry's Yiddish labels. The first entry in
  order wins.
- **Rewrite:** the base name and those labels become English.
- **Skipped** when the file declares the name N.

## 4. Evidence

- **Prototype passes everything.** Against the throwaway prototype (`scratch/repo`, diff in
  `prototype.diff`), with the held test moved in:
  - `NO_COLOR=1 swift test --skip-build --filter 'T0104_'` gives
    `✔ Test run with 22 tests in 3 suites passed`;
  - `NO_COLOR=1 swift test --skip '\.W08_'` gives
    `✔ Test run with 592 tests in 75 suites passed` (570 + 22, so the prototype broke no locked
    test);
  - `GIKH_ROOT=$S bash scripts/checks/W04.11.sh` prints its pass line ("gikh compile linked
    ביבליאָטעק next to the tool, through a symlink and with --bibliotek: …"; 64 s with the
    library already built);
  - `W01.5` and `W04.7` pass on the prototype (status 0).
- **Unmodified head fails as it should** (`scratch/repo3` = workspace copy, new files included,
  `swift build --build-tests -Xswiftc -warnings-as-errors` exit 0):
  - The two live suites give `✘ Test run with 15 tests in 2 suites failed … with 26 issues`. The
    positive tests fail; the guard tests pass, as they should: no manifest, calls not renamed, a
    non-manifest qualifier, and C→B.
  - W04.11 fails at A1 with `main.gikh:1:13: error: no such module '״יסוד'` and the line
    `A1: gikh compile of a program with wrapped names exited with 1`.
- **Hashes.** `evidence/W04/0104-tests-before-lock.sha256` lists 15 files;
  `shasum -a 256 -c` reports them all OK.
- **Lock.** `python3 -I scripts/testlock.py verify` reports only that the new files are not
  locked yet (expected).

## 5. What a wrong implementation could still pass

- **Lookup.** W04.11 does not prove which directory was searched beyond "next to the real
  executable" and "the given one". An implementation that also searched the working directory
  or `PATH` would pass. So would one whose `-I` exposes GikhCore, SwiftSyntax and Yams to user
  programs (the whole bin directory, as in the prototype); a later task may narrow `-I` to a
  directory of links to the wrapper modules only.
- **Message wording.** The check asserts only key substrings: the directory, the build command,
  `--bibliotek`, ביבליאָטעק.
- **Implicit file contents.** Nothing checks the implicit file's text inside `gikh compile`, only
  its effect: stdlib names resolve, and line numbers are unchanged.
- **`override`.** The fixtures have no nested class inside a class, no `override` of a subscript,
  no `class` methods (`override class func`), and no `_`→label case.
- **`enum-case-pattern`.** No `catch` patterns, `.N?` optional patterns, or generic qualifiers
  (`״אויסגאנג<…>.הצלחה`); a rule that ignored them passes.
- **`variadic`.**
  - Module-qualified calls (`״גיך.דרוקן(…)`) and bare references (`let f = דרוקן`) are untested.
  - `variadicEntries` is tested only on a fixture manifest and lexicon. That the CLI wires it to
    the compiled lexicon is proved only by W04.11's `דרוקן(…, אָפּטײלער:)`.

## 6. Choices no decision settles (for the orchestrator)

1. The lookup rule of section 1 (B). This needs a D-number, and an amendment of BG §16.1 item 3,
   which says "always links", and of docs/b-to-c.md §8.2 (new option `--bibliotek`; the note line;
   when the implicit-imports file is written).
2. **The variadic table's source** (new data in `ModeCDictionaries`, computed by the CLI from the
   compiled lexicon). Rejected alternatives:
   - Writing a `yiddish:` field into the manifest's unwrapped items would change the manifest
     format, and the locked W07 fixture `Tests/Fixtures/W07/expected/manifest.yaml` pins
     `{… "log(_:)", reason: variadic, fallback: variadic}` byte for byte.
   - Dictionary-5 entries would put translations in a hand-kept file.

   This makes B→C's input depend on lexicon words for these symbols. Since A→B wrote the name
   from the same lexicon, the two agree by construction.
3. The three fallback rules of section 3, especially:
   - the "shared English" choice when no namespace decides;
   - skipping names the program declares itself;
   - leaving an override untouched when a label has no internal name.
4. Test names and places:
   - the `T0104_` suite prefix (skip with `--skip '\.T0104_'` until implemented);
   - fixtures in `Tests/Fixtures/T0104/`;
   - the check ID W04.11, as the brief asked, though the task's waypoint is W09;
   - three placeholder keywords added in the test helper (not in a fixture lexicon file), so no
     locked W03 fixture changes.

## 7. Files added (all new; nothing existing changed)

- `Tests/GikhCoreTests/T0104Support.swift`
- `Tests/GikhCoreTests/T0104_OverrideFallback.swift`
- `Tests/GikhCoreTests/T0104_EnumCasePatternFallback.swift`
- `Tests/Fixtures/T0104/manifest.yaml`
- `Tests/Fixtures/T0104/override.gikh`, `Tests/Fixtures/T0104/override.expected`
- `Tests/Fixtures/T0104/enum-case-pattern.gikh`, `Tests/Fixtures/T0104/enum-case-pattern.expected`
- `Tests/Fixtures/T0104/variadic.gikh`, `Tests/Fixtures/T0104/variadic.expected`
- `Tests/Fixtures/T0104/held/T0104_VariadicFallback.swift.txt`
- `Tests/Fixtures/W04/bibliotek-compile/main.gikh`, `error.gikh`, `expected-output.txt`
- `scripts/checks/W04.11.sh` (executable)
- `evidence/W04/0104-tests-before-lock.sha256`, `evidence/W04/0104-tests-report.md`

No build ran in the workspace; every build and test ran in scratch copies. There were no
spurious failures, so nothing was written to `evidence/spurious/`.

VERDICT: DONE
