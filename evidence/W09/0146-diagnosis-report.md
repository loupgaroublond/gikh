# Task 0146: diagnosis and tests

Workspace `.worktrees/t0146-tests` at `f41bb84d`. Toolchain: Swift 6.4.2, Xcode 27.2. Nothing in `Sources/` was
changed; all experiments were hand-made in scratch (deleted).

## 1. Reproduction (plain swiftc, no app)

```
swift build --product ביבליאָטעק                     # 21 s; products in .build/debug
cat > main.swift <<'EOF'
import SwiftUI
import ביבליאָטעק
@MainActor func make() -> some View { Text("a").עטיקעט(1) }
@MainActor func make2() -> some View { Text("a").אויפֿגאַבע { } }
print(type(of: make()))
print(type(of: make2()))
EOF
swiftc -swift-version 6 -I .build/debug -L .build/debug main.swift -lביבליאָטעק -o repro
```

Result: the same two undefined symbols as W09d.7 (`opaque type descriptor for <<opaque return type of
SwiftUI.View.tag(_:includeOptional:)>>` and `…View.task(name:priority:file:line:_:)>>`, referenced from `main.o`).
The same program in English (`.tag(1, includeOptional: true)`, `.task { }`) links and prints
`ModifiedContent<Text, _TagTraitWritingModifier<Int>>` and `ModifiedContent<Text, _TaskModifier2>`.

A framework-free reproduction is the fixture `Tests/Fixtures/T0146/` (module Kit built with library evolution
as a dylib plus `.swiftinterface`; see the tests).

## 2. The cause

Three facts together.

1. **Both originals have an opaque result whose underlying type depends on availability.** Their bodies in the
   interface are `if #available(… 26.x …) { return modifier(A) } return B`. For such a type the compiler cannot
   replace `some View` by one underlying type, so every user needs the *opaque type descriptor*. For a
   client-emitted function the framework exports no such symbol; the user's module must emit it.
   Control: a client-emitted function with ONE underlying type never needs the descriptor (fixture `plain(_:)`
   links through a transparent wrapper).
2. **The compiler emits that descriptor only in a module whose own source names the declaration.** When the
   reference arrives through an inlined body from another module (the `@_transparent` wrapper), the client
   object gets the function body (`weak private external`) but only a *reference* to the descriptor: IR
   `@"…lFQOMQ" = external hidden global`, `nm`: `(undefined) external`. Evidence that this is the compiler and
   not the wrapper: in pure English, with no wrapper library, a client-emitted `outer()` whose body calls the
   client-emitted `tag` fails to link in the same way when the client calls only `outer()`; a file that calls
   both the wrapper and the original links. The wrapper's attribute does not matter: `@_transparent`,
   `@inlinable`, `@_alwaysEmitIntoClient`, `-O`, library evolution all leave the reference undefined.
   (Why the compiler does this is my reading of its behaviour; I could not read its source: no network.)
3. **The only definition is in the wrapper module's object, and it is local there.** ביבליאָטעק's module calls
   the original from its own source, so `״גיך־ו״י.o` defines both descriptors, hidden (`weak private external`
   in the raw object). Xcode and `swift build` (swiftbuild) make a package target's object with `ld -r`, which
   turns hidden symbols local: `nm -m` shows `non-external (was a private external)`. So nobody can satisfy the
   client's reference. Evidence: the same wrapper object linked raw → links; after `ld -r` → fails;
   `ld -r -keep_private_externs` → links; as a dylib → fails.

So: nobody is *supposed* to emit it for the client except the client itself, and the client does not when the
use reaches it through another module's inlined code.

Side finding: a client-emitted *property* with such a type does not link even when read directly in English
(`Kit.Shape.shown` in a first version of the fixture). Nothing of that kind can be wrapped or used at all.
`@backDeployed` declarations cannot have opaque results, so that attribute contributes nothing.

## 3. The affected originals

Ground truth from the compiler rather than from attribute matching: the library's objects define an SDK
declaration's opaque type descriptor exactly when the library had to emit it itself.
`nm .build/debug/״*.o | grep 'QOMQ$'` gives 141 descriptors; 139 are the wrappers' own; **2** belong to SDK
declarations (`evidence/W09/0146-affected-originals.txt`):

- `SwiftUI.View.tag(_:includeOptional:)` (SwiftUICore interface line 14501, `@export(implementation)`)
- `SwiftUI.View.task(name:priority:file:line:_:)` (SwiftUI interface line 6500, `@export(implementation)`)

Other selected originals are client-emitted with an opaque result (for example `ShapeStyle.secondary`,
`View.symbolEffect(_:options:value:)`, overloads of `badge`, `help`, `navigationTitle`, `searchable`,
`transition`, `opacity`, `chartYAxisLabel`); they have one underlying type and are not affected. My attribute
script could not resolve overloads reliably (26 ambiguous, 24 unresolved rows), so I do not give a count for
that superset; the `nm` method is exact and should be rerun after each SDK change.

## 4. Proposed fix, and what it does not cover

**Fix 1 (generator; what the tests pin).** For an original that is client-emitted (`@export(implementation)`
or `@_alwaysEmitIntoClient`) AND has an opaque result AND whose body contains `#available`/`#unavailable`,
write `@inline(never)` where the wrapper has `@_transparent`:

```swift
extension SwiftUICore::View {
    @available(iOS 13.0, macOS 10.15, tvOS 13.0, watchOS 6.0, *)
    @inline(never) public nonisolated func עטיקעט<V>(_ tag: V, אַרײַנרעכענען־אָפּציאָנעל includeOptional: Swift::Bool = true) -> some SwiftUICore::View where V : Swift::Hashable {
        self.tag(tag, includeOptional: includeOptional)
    }
}
```

The client then calls the wrapper and names only the wrapper's own opaque type, whose descriptor the library
exports. Experiment: a scratch copy of the package with `@_transparent` removed from the two wrappers,
`swift build --product ביבליאָטעק`, then the reproduction and `Tests/Fixtures/T0146/real/yiddish.swift`: both
link and print exactly the English program's three types. (`@inline(never)` and no attribute behave the same;
the attribute makes the form recognisable.)

Costs:
- `BibliotekForms` (W07.1's form check and the dictionary derived from the library, so C→B) requires
  `@_transparent`; it must accept `@inline(never)` on a function with an opaque result. The manifest does not
  change. `gikh bridge --generate --check` changes only through the two regenerated wrappers.
- BG §7.2 ("`@_transparent` on every function") gets an exception; the two calls cost one real call.
- **W09x.11** (`scripts/examples/sil_parity.py`, locked) assumes every wrapper is inlined: lines calling these
  two wrappers will show the wrapper, not the original. It needs a reviewed change (swiftdata's
  `BookEditorView` uses both).
- W07/W08 fixture goldens: no fixture has such a declaration, so none should change; not run.

**Limit of Fix 1: Release.** When the library is compiled `-O` with whole-module (any release build; checked
with `swift build -c release` of the hand-fixed copy and a `-O` client), the client sees through the wrapper's
own opaque type and refers to the original's descriptor again: the same link error. `@export(interface)`,
`@_optimize(none)`, `@_semantics("optimize.no.crossmodule")` do not help; library evolution on the wrapper
module does (not settable in `Package.swift` without unsafe flags). The examples build Debug, so W09d.7 passes
with Fix 1, but a Release build of an app that uses `tag` or `task` does not link, before or after Fix 1.

**Fix 2 (alternative, covers Debug and Release, keeps `@_transparent`).** The app module itself names the
originals once: the build plugin (or `to-hybrid`) adds a file of internal anchors, e.g.
`func _anchor0<V: View>(_ v: V) -> some View { v.tag(0, includeOptional: true) }`. Checked by hand: links and
runs at `-Onone`, `-O`, with and without `-wmo`, library built `-O -wmo`; a `private` anchor is removed and
does not work. Library, manifest, goldens and W09x.11 stay as they are; the generator must still mark the
affected entries so the plugin knows what to anchor, and plain Swift users of ביבליאָטעק without the plugin
stay broken. The held tests do NOT fit this fix.

Rejected: `@inlinable`/`@_alwaysEmitIntoClient` wrappers (same failure); `dynamic` (links everywhere but the
view's type becomes `DebugReplaceableView`); `AnyView` or a wrapping view type (changes the type); a dynamic
ביבליאָטעק product (fails too); `-keep_private_externs` (not settable for a package target, and relies on an
accident).

## 5. The tests (held)

`Tests/Fixtures/T0146/held/*.swift.txt`, to be copied to `Tests/GikhCoreTests/*.swift`:

- `T0146Support`: fixture loading, generator run, xcrun runner.
- `T0146_1_ClientEmittedOpaqueWrappers` (6 tests, in-process): exact wrapper blocks for `mark(_:)`
  (`@_alwaysEmitIntoClient`) and `tag(_:twice:)` (`@export(implementation)`) with `@inline(never)`; the three
  controls stay `@_transparent` and exactly two wrappers are not; the form check accepts the generated file;
  the derived dictionary keeps all six names; a forwarding function with neither attribute is still a violation.
- `T0146_2_WrappersLink` (2 tests, subprocesses): the fixture (Kit dylib + generated wrapper module through
  `ld -r` + Yiddish client; output equals the English client's six lines; about 2 s red, estimated 5 s green);
  the real library (`real/yiddish.swift` against the build's `libביבליאָטעק.a`; output equals
  `real/english.swift`'s three types; 1.3 s red, about 10 s green by hand).

Red run at head (`evidence/W09/0146-tests-red-run.log`): `swift build --build-tests -Xswiftc
-warnings-as-errors` then `swift test --skip-build --filter 'T0146_'`: 8 tests, **6 fail, 2 pass** (the form
check and the dictionary pass today and guard the fix). Both link tests fail with the undefined descriptors.
No green run of the suites: there is no generator fix; the real-library pair was green by hand against the
hand-fixed library.

A wrong implementation could still pass: one that keys on the attribute and `#available` textually but misses a
conditional type written another way; one that works in Debug only (see the limit above).

## 6. Choices the task did not settle

1. Held files are under `Tests/Fixtures/T0146/held/`, not `Tests/GikhCoreTests/` as the brief said: a
   `.swift.txt` in the test target is an "unhandled file" build error.
2. The marker is `@inline(never)` rather than no attribute.
3. The criterion includes "the body has an availability condition" (precise: 2 wrappers) rather than every
   client-emitted original with an opaque result (more wrappers lose inlining, more W09x.11 differences).
4. The real-library test needs the default build system's layout (`libביבליאָטעק.a` beside `gikh`) and records
   an issue otherwise.
5. I recommend Fix 1 for this task because it is the generator fix the task asks for; whether Release must
   link (Fix 2) is a decision for the user.

## 7. Not done, and state

- W09d.7 itself was not rerun (no fix exists); `gikh bridge --generate` was not needed.
- `python3 -I scripts/testlock.py verify` reports 28 problems, all of them my 14 new files under
  `Tests/Fixtures/T0146/` not being locked yet; no existing file was touched.
- Nothing was refused by the permission system; no spurious failure occurred.
- Files added: `Tests/Fixtures/T0146/` (14 files, hashes in `evidence/W09/0146-tests-before-lock.sha256`),
  `evidence/W09/0146-diagnosis-report.md`, `0146-affected-originals.txt`, `0146-tests-red-run.log`,
  `0146-tests-before-lock.sha256`.
- Deleted: the workspace's `.build` and `.swiftpm`, all scratch builds. Workspace 25 MB, scratch 68 KB.

## Rework for D-0120 (anchors in the app module) — NOT carried out: context limit reached

I received D-0120 at the context limit the brief sets (about 200k tokens), so per the brief I write down what
I know and stop. **No held file was changed: `Tests/Fixtures/T0146/held/` still pins Fix 1 (`@inline(never)`)
and must not be locked or implemented as it stands.** Nothing below was run after the decision; what was
checked earlier is marked as such.

### What is still valid in the workspace

- The fixture module (`Kit.swift`, `Kit.swiftinterface`, `config.yaml`, `selection.yaml`, `lexicon/`) and the
  four client programs (`client/`, `real/`). They fit Fix 2 unchanged; the Yiddish clients must still contain
  no English call of an affected original.
- In `T0146_1…`: `everyOtherWrapperStaysTransparent` minus its `@inline(never)` count line,
  `theFormCheckAcceptsTheGeneratedFile`, `theDerivedDictionaryKeepsTheWrappers…` (controls).
- `T0146Support` and the build steps of `T0146_2…` (Kit dylib, wrapper module through `ld -r`, xcrun runner).

### What must be dropped or rewritten

- `notInlinedFunction`, `notInlinedExported`, the two tests that compare against them, the count of
  `@inline(never)`, and `aWrapperWithNeitherAttributeIsStillAViolation`. Replace by: the wrappers of
  `mark(_:)` and `tag(_:twice:)` are the ordinary `@_transparent` blocks.
- Both link tests: the Yiddish client is compiled together with an anchor file (same module), in four
  configurations (client `-Onone`/`-O`, wrapper module or library debug/`-O -wmo`), and a negative control:
  without the anchor file the link fails (so the test cannot pass by accident).

### Proposed interface (numbered choices; none verified against the code — I have not read how
`gikh implicit-imports` or `transpile-for-build` work)

1. **Record.** A top-level list `anchors:` in `bibliotek/manifest.yaml`, written by the generator, one row per
   affected original in manifest order: `{module: <the interface module an app imports, e.g. SwiftUI>,
   namespace: …, english: …, declaration: "<the anchor's Swift text>"}`. Empty list when none. The generator
   decides by: client-emitted attribute, opaque result, and an availability condition in the body
   (the same criterion as section 4; cross-check: `nm`, 2 rows today).
2. **Anchor text.** Derived mechanically from the same data as the wrapper, so no argument values need
   inventing: the wrapper's block with `internal` visibility (no `public`, no `@_transparent`), English
   labels, no default values, and a reserved name `_gikh_anchor_<n>` (n = row index), e.g.
   ```swift
   extension SwiftUICore.View {
       @available(iOS 13.0, macOS 10.15, tvOS 13.0, watchOS 6.0, *)
       nonisolated func _gikh_anchor_0<V>(_ tag: V, includeOptional: Swift.Bool) -> some SwiftUICore.View where V : Swift.Hashable {
           self.tag(tag, includeOptional: includeOptional)
       }
   }
   ```
3. **Where they are written.** In the file the build already generates for implicit imports
   (`_GikhImplicitImports.swift`), after its imports: the anchors of every row whose `module` the target's
   files import (directly or through the wrapper module of that group), in manifest order; nothing for other
   rows, so the cli app gets no SwiftUI import. Same bytes for the same inputs.

**Correction to choice 3 (orchestrator's note after I stopped; task 0155 in the main checkout at `3b15b27b`):**
the build plugin writes no `_GikhImplicitImports.swift` today; only `gikh compile` and check W09.0 add the
implicit imports, through `gikh implicit-imports`. So the anchors must not depend on that file existing for
plugin builds. Instead: a `gikh` subcommand or option that writes the anchor text for a target, given its
imports, which the plugin and `gikh compile` each call. The tests pin that command's output and the link
behaviour; the plugin wiring's own test belongs to task 0155. I did not design or check this command.

### What was checked by hand before the decision, and what was not

- Checked (small wrapper module, not the real library): internal top-level anchors
  `func _anchor0<V: View>(_ v: V) -> some View { v.tag(0, includeOptional: true) }` and the same for
  `task { }` in a second file of the client module link and run at `-Onone` and `-O`, with and without
  `-wmo`, wrapper module built debug and `-O -wmo`. A `private` anchor does not work.
- NOT checked: the extension-method form of choice 2; anchors against the real ביבליאָטעק built release;
  whether an unused internal anchor survives every optimisation setting Xcode's Release uses; Kit-fixture
  anchors. The successor must run these before pinning the text.

### What the implementer must not get wrong

- Anchors must be `internal`, in the app module itself (not in the library, not in a separate module).
- One anchor per affected original is enough (the descriptor is per declaration, not per instantiation).
- No anchor, and no import, for a framework the target does not import.
- A wrong implementation could still pass a Debug-only test, or a test whose Yiddish client names an original
  in English: hence the `-O` cases and the negative control.

### State

Files and hashes are as listed in section 7 (the hash file matches the Fix 1 held files; it must be
regenerated after the rework). The red-run log is the Fix 1 run. No builds are left in the workspace or scratch.

VERDICT: NOT DONE — D-0120 rework not started: context limit reached; held tests still pin the rejected Fix 1
