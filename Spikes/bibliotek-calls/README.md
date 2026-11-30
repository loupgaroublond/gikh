# Spikes/bibliotek-calls: real calls through the generated ביבליאָטעק (W07.8)

Task 0105, D-0057 item 5: "a check compiles real calls through the built library". A SwiftPM package
that depends on the root package by path (`../..`) and on the umbrella product `ביבליאָטעק` only. It is
the contract between the library and `scripts/checks/W07.8.sh`.

- `Sources/englishcalls/English.swift` (a library target of its own, so that its errors are reported even
  when the Yiddish calls fail too): English calls that must compile, and resolve to the originals, with
  `import ביבליאָטעק` present: `Text("a")`, `Spacer()`, `Capsule()`, `HStack { … }`, `VStack { … }`,
  `List { … }`, `Button("a") { }`, `URL(fileURLWithPath:)`, `String(contentsOf:encoding:)`,
  `d["a", default: 0] += 1`, and one call per wrapper module.
- `templates/Yiddish.swift.in`: the same calls with the Yiddish names and labels, written as tokens
  (`{{T namespace Type}}`, `{{N namespace signature}}`, `{{L namespace signature index}}`) that the check
  resolves from `bibliotek/manifest.yaml`, so the spelling (points included) is always the manifest's and a
  symbol that leaves the manifest fails the check by name. The committed `Sources/calls/Yiddish.swift` is a
  placeholder.
- `templates/ClassStatics.swift.in` → `Sources/classstatics/ClassStatics.swift` (a library target of its own):
  static members of classes through their Yiddish names (`NSColor`, `Bundle.main`, `FileManager.default`,
  `ProcessInfo.processInfo`, `URLSession.shared`, `NSFont.monospacedSystemFont`). D-0058: with wrappers that
  forward through `Self.<member>` the compiler crashes on these calls; the check reports the crash.
- `templates/Sendable.swift.in` (task 0108, D-0061 item 1): a View that passes a non-Sendable `() -> Void` value to
  Button's actions and to `onAppear`, in English and in Yiddish; the check compiles it (`swiftc -c`) against the built
  library. `templates/Ranking.swift.in` (D-0061 item 2): Label, Toggle, navigationTitle and Button with a literal and
  with a String value, English and Yiddish; the check compiles it with `-dump-ast` and requires the first parameter
  type marked on each line (the localized-key overload for a literal, the StringProtocol one for a String).
- `samples/English/Sample.swift` (D-0061 item 3): ordinary English code, in no target; the check compiles it with
  `-dump-ast` with and without `import ביבליאָטעק` and requires identical resolved declarations (and does the same
  for the five apps' Mode A sources when `.mode-a` or `GIKH_MODE_A_DIR` is present).
- `Sources/calls/main.swift` runs both and fails unless every non-UI value is the same in English and
  Yiddish. It is a command-line program: it opens no window and has no `App`.
- `Sources/sweep` and `Sources/sweepcontrol` hold placeholders; the check writes the label-free initializer
  sweep into them (with `import ביבליאָטעק`, and with the English frameworks only as the control).
- **The check does not build this directory.** It copies the package (without `.build`, `.swiftpm`) to a
  temporary directory, rewrites `path: "../.."` to the repository it checks (so `GIKH_ROOT` works), writes
  the generated files there and builds there. Nothing is left here, and `Package.resolved` is not
  committed (as for `Spikes/bibliotek-client`): the temporary copy resolves for itself.
