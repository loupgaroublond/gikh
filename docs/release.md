# The release phase (WR)

The phase the user added after W09 (D-0149, D-0150, D-0162; task 0192): Gikh is packaged so that a
stranger, or a fresh Claude session, can install it, put it into the Swift build, and build the
five example programs from a spec. This document is the phase's design and its exit checks,
written like a waypoint. Nothing in this phase is published; every check runs locally, and each
place where the real release differs from the local proof is listed in §7.

## 1. The artifact

One release, two doors (the user, D-0150 item 1):

| Door | What a user gets | Who uses it |
|---|---|---|
| **The Swift package** (this repository at a version tag) | the build plugin `GikhPlugin`, one library product per wrapper module, the `gikh` executable product | every Gikh project: `swift build` and Xcode build `.gikh` files through the plugin |
| **The Homebrew formula** `gikh` (in a tap) | the `gikh` command on `PATH` | a developer at the terminal: `to-yiddish`, `to-english`, `fmt`, `verify`, `to-hybrid`, `lexicon`, `scan` |

Only the tool is released: the package's products are the plugin, the wrapper modules and the
command. The example apps and the viewer stay in the repository as examples and as the test of
the release; they are no products (D-0150 item 4).

### 1.1 Package products

- `GikhPlugin` (build-tool plugin), `gikh` (executable), `GikhCore` (library; kept, as today).
- **One library product per wrapper module**, named as the module (`״יסוד`, `״גיך־ו״י`,
  `״אַרגומענט־צעגלידערער`, …; the list is `bibliotek/manifest.yaml`). An app depends on exactly the
  modules its files import (D-0147 item 2).
- **The umbrella product `ביבליאָטעק` stays for now.** D-0147 removes it, but removing it is not
  small: locked check W07.2 requires it, the locked fixtures of T0155 and three Spikes depend on
  it, `gikh compile` looks for it, and all five example projects link it. The public documents
  never mention it. Its removal is its own task (§6, choice C3).

### 1.2 How the plugin finds `gikh`: built from the package

The plugin keeps its dependency on the package's own `gikh` executable target
(`context.tool(named: "gikh")`); it never looks for a `gikh` on `PATH`. Reasons:

1. The package route must work without Homebrew.
2. Xcode runs plugins without the user's shell `PATH`, and a plugin runs in a sandbox: a tool
   found on `PATH` would work in a terminal and fail in Xcode.
3. The transpiler that builds the code is always the one of the package version the project
   pinned, so a Homebrew `gikh` of another version can never change a build. That is the
   user's warn-only rule in its strongest form: **there is no version check at all**, because
   the two never meet (D-0150 item 2).
4. A prebuilt binary (`.binaryTarget` artifact bundle) needs a published URL and checksum per
   release and a signed build pipeline; it is an optimization for later (choice C2).

The cost: a project's first build compiles `gikh` and swift-syntax (a few minutes, about 2 GB in
the build directory per project). §7 says how to avoid it later.

The plugin decides whether to write the implicit-imports file (docs/bibliotek-generator.md §16.1a)
from the target's dependencies; it now recognizes a dependency on any wrapper product, not only
the umbrella.

### 1.3 The Homebrew formula

`release/homebrew/gikh.rb.in` is the formula with four tokens, filled by
`scripts/release/local-release.sh`: the source tarball URL, its SHA-256, the version, the
homepage. It builds from source with the Swift of the installed Xcode
(`swift build -c release --product gikh --disable-sandbox`) and installs `bin/gikh`. It needs
Xcode at build time and nothing from Homebrew. Its `test do` block runs `gikh --version` and a
`to-yiddish`/`to-english` round trip of a two-line file.

### 1.4 Versions

- One version number, `GikhCore.version`, printed by `gikh --version`; the release tag of the
  repository is the same number (SwiftPM needs a semantic-version tag). The first release is
  `0.1.0`.
- The formula's version is the tag's. A project pins the package with `from: "0.1.0"`; brew
  upgrades the command on its own schedule. A mismatch is allowed and not checked (§1.2 item 3).

## 2. What a user project looks like

**A SwiftPM command-line project:**

```swift
// swift-tools-version: 6.4
import PackageDescription
let package = Package(
    name: "hello",
    platforms: [.macOS("27.0")],
    dependencies: [.package(url: "<package URL>", from: "0.1.0")],
    targets: [
        .executableTarget(
            name: "hello",
            dependencies: [.product(name: "״יסוד", package: "gikh")],
            plugins: [.plugin(name: "GikhPlugin", package: "gikh")]),
    ])
```

with `Sources/hello/*.gikh` and nothing else. `swift build` and `swift run` work as usual.

**An XcodeGen app project** (`project.yml`, generated with `xcodegen generate`, built with
`xcodebuild … -skipPackagePluginValidation`): the package under `packages:`, the wrapper
products under the target's `dependencies:`, the plugin under `buildToolPlugins:`, and
`EXCLUDED_SOURCE_FILE_NAMES: "*.gikh"` so that Xcode does not try to compile `.gikh` files
itself. The exact lines are in `docs/install.md`.

**Writing the code.** Write Swift as usual (Mode A), convert it with
`gikh to-yiddish Sources-en -o Sources --project . --module <Target>`, which records the
translations of the project's own names in `לעקסיקאן.yaml`, then build. `gikh to-english` gives
the English back. Names `to-yiddish` cannot translate stay English and are reported; the project
dictionary is where the author gives them Yiddish names.

## 3. The public install instructions

`docs/install.md`, written for a stranger who has a Mac with Xcode, Homebrew and XcodeGen:
install the command, add the package to a SwiftPM project, add it to an XcodeGen project, the
write-convert-build loop, the module list, and troubleshooting (the first build is slow, the
plugin trust prompt, the `.gikh` exclusion). It contains four tokens (`@GIKH_PACKAGE_URL@`,
`@GIKH_TAP@`, `@GIKH_TAP_URL@`, `@GIKH_VERSION@`); `scripts/release/render-install.sh` fills
them, with local values for the proof and the acceptance run, with the published ones at release.

## 4. The acceptance run

`scripts/release/acceptance.sh` makes a fresh directory outside the repository, puts in it only
`SPEC.md` (`docs/release-acceptance-spec.md`, a product spec of the five programs, with no
source, layout or identifiers of `Examples/`) and `INSTALL.md` (the rendered install
instructions), starts `claude` in a detached tmux session there with a fixed prompt, and prints
how to watch it. The session installs `gikh` with `brew` from the tap, adds the package by its
URL, writes the five programs, converts them to `.gikh`, generates the Xcode projects with
XcodeGen and builds them. It writes `DONE` (or `BLOCKED: <reason>`) into `STATUS` when it stops.
The orchestrator starts the run, not this lane.

Evidence it leaves, collected by `scripts/release/collect-acceptance.sh` into
`evidence/WR/acceptance/`: the transcript (the tmux scrollback and the session's JSONL), the
five projects' sources (`.gikh`, `project.yml`/`Package.swift`, `לעקסיקאן.yaml`, no build
products), the build logs, the list of built products, and a count of Latin-letter names left in
the `.gikh` files. Screenshots of the four GUI apps are taken by the orchestrator, looked at,
then committed (task 0192).

## 5. Exit checks

The checks are in `scripts/release/checks/WR.<n>.sh` (same format as `scripts/checks/`: second
line `# name:`, exit 0 to pass), run by `scripts/release/check.sh`. They are not under
`scripts/checks/` because WR.4 installs software with Homebrew and WR.6 needs a finished
acceptance run: neither belongs in every full run of `scripts/check.sh`.

| ID | What it proves | How |
|---|---|---|
| WR.1 | The package offers a library product per wrapper module of `bibliotek/manifest.yaml`, named as the module, and the plugin and `gikh` products | `swift package dump-package` against the manifest |
| WR.2 | A SwiftPM package **outside** the repository, depending on the Gikh package and on single wrapper products (no umbrella), builds its `.gikh` sources with `swift build` and runs with the expected output | copies `evidence/WR/proof/swiftpm` to a temporary directory, points it at this tree, builds, runs |
| WR.3 | An XcodeGen app project outside the repository with `.gikh` sources, wrapper products and the plugin generates and builds with `xcodebuild` | copies `evidence/WR/proof/xcode`, `xcodegen generate`, `xcodebuild build`; the `.app` exists (no launch) |
| WR.4 | The formula from a local tap installs a `gikh` on `PATH`; `gikh --version` prints `GikhCore.version`; `to-yiddish` then `to-english` of a file outside the repository gives the file back; uninstall and untap leave nothing | `local-release.sh`, `brew tap`, `brew install --build-from-source`, `brew test`, then `brew uninstall`, `brew untap` |
| WR.5 | The public documents are fit to publish: the rendered `install.md` has no token left and names only products that exist; the spec quotes no line and no identifier of `Examples/*/Sources`; no committed WR file holds a home-directory path | text checks |
| WR.6 | The acceptance run succeeded: `STATUS` is `DONE`; five projects, each with only `.gikh` sources, built products present (four `.app`s, one executable); the package came by URL, not a path into this repository; `gikh` came from `brew`; the transcript never reads this repository | reads `evidence/WR/acceptance/` |

WR.1–WR.5 are this lane's; WR.6 passes only after the orchestrator's acceptance run.

## 6. Choices for DECISIONS.md

- **C1. The plugin runs the package's own `gikh`, built from source** (§1.2). Alternatives: a
  `gikh` on `PATH` (breaks in Xcode and without Homebrew), a binary artifact bundle (needs a
  publishing pipeline). Consequence: no version check exists anywhere.
- **C2. No binary target in the first release.** The first build of a project compiles
  swift-syntax. A `.artifactbundle` of `gikh` can be added later without changing user projects.
- **C3. The umbrella product stays, undocumented, until a task removes it** with the locked
  checks and fixtures that need it (§1.1). Per-module products are added now, so D-0147 holds
  for every new project.
- **C4. The formula builds from source**, with no Homebrew dependencies; bottles later.
- **C5. The first version is 0.1.0**, one number for tag, formula and `gikh --version`.
- **C6. The install instructions carry four tokens** filled at render time, so that the local
  proof and the real release use the same text and only the URLs change.
- **C7. WR checks live in `scripts/release/checks/`**, outside the full run (§5).
- **C8. The acceptance run's bar.** Asserted: the five programs build from `.gikh` sources with
  the released toolchain. Reported, not asserted: English names left in the `.gikh` files (a
  fresh session can name its own declarations in `לעקסיקאן.yaml` but cannot add canonical
  words), and behaviour beyond building (the orchestrator's screenshots).
- **C9. The session under test is told not to read this repository**; WR.6 checks its
  transcript for the repository's path. The machine is shared, so this is a rule and a check,
  not a wall.

## 7. Local proof against the real release

Each place that changes at publication is a value passed to `local-release.sh` and
`render-install.sh`, never an edit of the documents:

| Place | Local proof | Real release |
|---|---|---|
| package URL | `file://<scratch>/gikh.git`, a one-commit git repository made from the current tree and tagged | the public git URL of this repository, tag `0.1.0` |
| formula `url` | `file://<scratch>/gikh-0.1.0.tar.gz` | the tag's source tarball on the host |
| tap | `brew tap gikh/local <scratch>/homebrew-gikh` (a local git repository) | `brew tap <owner>/gikh` (a public `homebrew-gikh` repository) |
| `homepage` | `https://example.invalid/gikh` | the repository's page |
