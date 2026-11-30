# Handoff: reviewer-w07

I reviewed W07 (ביבליאָטעק, `gikh bridge`, dictionaries 2 and 5) three times. The reports are on the branch:
- `evidence/W07/review.md`: verdict DISAGREE. It found F1–F4 (must-fix) and F5–F10.
- `evidence/W07/review-2.md`: verdict DISAGREE. F1–F4 were fixed; it found G1 (language mode) and G2 (the mirror rule).
- `evidence/W07/review-3.md`: verdict AGREE WITH FINDINGS. It found H1–H4.

Read them for the findings. This file holds what is not in them.

## Scratch (job tmp, not durable; regenerate if gone)

Root: `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w07-review/`.

- `scan/scan.py`: renames-only scanner. Strip the leading `@_disfavoredOverload ` first, or it misreads declarations (see `r3/` for the stripping snippet in review-3's run).
- `scan/dups.py`: finds duplicate wrappers.
- `scan/amb.py`: wrappers callable without a Yiddish label.
- `scan/cmp.py`: side-by-side of a wrapper and its original. Usage: `"Type|english(labels:)"`.
- `r3/mirror.py OLD NEW`: mirror-rule audit. OLD is the first-review library kept in `tree/Sources/ביבליאָטעק`, with its `.build` still holding the OLD library's modules, useful for "old vs new" error diffs.
- `apps/`:
  - `run.sh`: A→B→A, verify, to-hybrid on copies of `.mode-a`.
  - `latin.py`: Latin-token scan of Mode B.
  - `tc.sh`: prepares the Mode C dir.
  - `tcpf.sh`: per-file type-check.
  - `tcpf-old.sh`: the same against the old library.

## Probes that found real defects (exact forms)

- **Calling wrappers at all.** Before review 1, no check called a wrapper. I used `printf 'import ביבליאָטעק\n@MainActor func f() -> some View { %s }\n' "$expr" > one.swift; xcrun swiftc -typecheck -swift-version 6 -I <ws>/.build/out/Products/Debug -target arm64-apple-macosx27.0 one.swift`. The built modules live in `.build/out/Products/Debug`, not in `…/Modules`. This found F2 (`Text("a")` ambiguous), F3 and F4.
- **True Mode C error counts.** `swift build` stops at the first failing file, which is why the implementer reported 22 errors and the real count was 158. Use per-file `swift-frontend -frontend -typecheck -primary-file F <others>` with the SDK macro plugin flags: `-plugin-path <toolchain>/usr/lib/swift/host/plugins -external-plugin-path <platform>/usr/lib/swift/host/plugins#<platform>/usr/bin/swift-plugin-server`, taken from `swiftc -###`. Without them, `@State`/`@Observable` give false errors.
- **"Resolves the same."** Compile each app's Mode A twice with `-dump-ast` (the output goes to stderr), once with `import ביבליאָטעק` prepended to every file and once without. Then diff the sorted `decl="…"` lists with `@path` and `0x…` stripped. W07.8 now does this.
- **Ranking twins.** Put English and Yiddish calls in `let a1 = …; let a2 = …` pairs, run `-dump-ast`, and map `pattern_named "a1"` to the first matching `decl=`. This found H1 (`overlay`). Keep the probed wrappers in a SEPARATE module. A wrapper in the client module gets preferred, which confounds ranking.
- **Concurrency parity.** `r3/conc/twins.swift` holds e/y pairs. Compile them as a client in `-swift-version 6`, then `5 -enable-bare-slash-regex`, then `5 … -strict-concurrency=complete`, and compare the diagnostics per function. This found G1, and the cause sits in each interface's `swift-module-flags` (`-language-mode 5`).
- **Codegen-only crashes.** `-typecheck` passes but `swiftc -c` segfaults, as with D-0058's `Self.member` in a class static. Any check of wrappers must compile, not only type-check.

## Weak points and doubts I did not fully write down

- The selection is per symbol (namespace + full label list), but overload resolution is per base name. That gap is H1, and I suspect more cases exist than `overlay`. Nobody has enumerated them. An honest check would take every wrapped base name, synthesize the shortest call (defaulted labels omitted), and compare English and Yiddish resolution.
- The mirror rule depends on `@_disfavoredOverload` being single-level and on ranking ties being broken by specialization. I verified this only on SwiftUI title overloads (key, Resource, StringProtocol). A compiler update could change it, and W07.8's 14 ranking calls are the only guard.
- `Package.swift` language modes are hand-kept (H4). A changed SDK interface mode would go unnoticed until task 0106 adds the comparison to W07.2.
- `swift-synthesize-interface` prints CGFloat as `Double` (F5). Other Clang typedef mappings (NSInteger, Bool vs ObjCBool, CFString) may be mis-typed the same way. I only checked CG geometry.
- `_modify`/`unsafeMutableAddress` were fixed in the reader, but I did not sweep every property for setter parity against its original. That sweep is cheap: compare `settable` with the interface's accessors over all wrapped vars.
- D-0058 class statics forward to the base class's member and ignore subclass overrides. This is accepted as a limit, and no test pins it down.
- The 22 dropped overloads (H3) are invisible to `--coverage`.
- W07.5's step 2 still fails on the real `.mode-a` (G4, lock change pending).
- The W07.8 sweep synthesizes only 9 calls.
- My review-2 total of "36,507" was an addition slip; the right figure is 30,507, as corrected in review-3.

## What a W08/W09 reviewer should attack first

1. **W08 `gikh scan`.** Does it see members used only inside macro expansions (`#Predicate`), implicit `callAsFunction`/`wrappedValue`, synthesized requirements, and protocol member aliases (`ReadConfiguration`, `Context`, `Content`)? The implementer's hand selection missed exactly those (review-1 F1). Cross-check it against the `-dump-ast` reference lists of the five apps (`apps/modea`).
2. **W09 fallbacks.** Take the 134 per-file Mode C errors (`apps/out/*/tcpf-errors.txt`, categories in review-3) as the work list. Then:
   - check that each fallback class (requirement, untranslated, variadic, implicit names `newValue`/`oldValue`/`error`, the compiler `subscript(keyPath:)` label, `@escaping` written as a Yiddish attribute) is written back in English by B→C and recorded as `fallback` source-map entries;
   - check that C→B undoes it byte-exactly (model it on `Tests/GikhCoreTests/W07_6_BToC.swift`).
3. **Silent meaning changes.** A Yiddish build that compiles is not proof. Diff resolved declarations of Mode C against Mode A (`-dump-ast`) and compare runtime output of the apps' non-GUI logic. H1-type sibling capture compiles cleanly.
4. **Measure, don't trust "N errors".** Recount with per-file type-checking. Watch for "unable to type-check in reasonable time": D-0062 attributes these to already-broken expressions, which held in review-3 for all four.
5. **Locked fixtures.** Several `Package.resolved` files under `Spikes/` and `Tests/` are locked. Never build there; copy to scratch. Two builds in parallel on this machine can give a spurious warning-as-error.

HANDOFF: COMPLETE
