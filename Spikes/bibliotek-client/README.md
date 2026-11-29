# Spikes/bibliotek-client: client of the generated ביבליאָטעק (W07.2)

A SwiftPM package with one executable target, `client`, built with warnings as errors. It depends
on the root package by path (`../..`, `.package(name: "gikh", ...)` as in `Spikes/plugin-hello`) and
on one product only: the umbrella library `ביבליאָטעק`. It is the contract between the library and
`scripts/checks/W07.2.sh` (docs/w07-test-plan.md §4.2).

- The committed `Sources/client/main.swift` is a placeholder (`import ביבליאָטעק`).
- **The check does not build this directory.** It copies the package (without `.build` and
  `.swiftpm`) to a temporary directory, rewrites `path: "../.."` to the absolute path of the
  repository it checks (so `GIKH_ROOT` works), deletes the files in `Sources/client/` and writes
  `main.swift` and `reexport<N>.swift` from `bibliotek/manifest.yaml`:
  - `main.swift` imports only the umbrella. For every module of the manifest it writes
    `_ = <framework symbol>.self` (a fixed table in the check: `Swift.Int`, `Foundation.Date`,
    `SwiftUI.Text`, `Charts.BarMark`, `SwiftData.ModelContainer`, `AppKit.NSView`,
    `Observation.ObservationRegistrar`, `CoreGraphics.CGFloat`, `UniformTypeIdentifiers.UTType`,
    `ArgumentParser.ArgumentHelp`), which proves umbrella, wrapper and framework are linked by
    `@_exported import`, and `_ = <Yiddish type>.self` for the module's first non-generic type in
    its top-level namespace, which proves the umbrella re-exports the wrapper.
  - `reexport<N>.swift` imports only the compiled name of module M and uses the first non-generic
    Yiddish type of a group M declares in `reexports`.
- The result is built with `swift build -Xswiftc -warnings-as-errors`; any `warning:` in its log
  fails the check. The client is never run and has no `App`.
- Nothing is ever left in this directory by the check. `Package.resolved` is therefore not
  committed here: the temporary copy resolves for itself. (If one is committed later it is copied
  along and used.)
- Adding a module to `bibliotek/config.yaml` that is not in the check's table, or one without a
  non-generic top-level type in the manifest, makes W07.2 fail with a message that says so.
