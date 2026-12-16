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
| **The Swift package** (a separate, trimmed release repository at a version tag, §1.5) | the build plugin `GikhPlugin`, one library product per wrapper module, the `gikh` executable product | every Gikh project: `swift build` and Xcode build `.gikh` files through the plugin |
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
   pinned, so a Homebrew `gikh` of another version can never change a build. The two still meet
   in the files: the Homebrew `gikh` writes them (`to-yiddish`, `fmt`), the package's `gikh` reads
   them, and the build refuses a file not in its own `fmt` form. So the user's warn-only rule
   (D-0150 item 2) gets a warning where it is cheap: §1.4.
4. A prebuilt binary (`.binaryTarget` artifact bundle) needs a published URL and checksum per
   release and a signed build pipeline; it is an optimization for later (choice C2).

The cost: a project's first build compiles `gikh` and swift-syntax (measured with warm SwiftPM
caches: 30 to 65 s and 550 to 750 MB per project; longer on a new machine, which must first fetch
swift-syntax). §7 says how to avoid it later.

The plugin decides whether to write the implicit-imports file (docs/bibliotek-generator.md §16.1a)
from the target's dependencies; it now recognizes a dependency on any wrapper product, not only
the umbrella.

### 1.3 The Homebrew formula

`release/homebrew/gikh.rb.in` is the formula with three tokens, filled by
`scripts/release/local-release.sh`: the source tarball URL, its SHA-256 and the homepage (the
version comes from the URL). The SHA-256 is of the file the formula downloads: with
`GIKH_TARBALL_URL` the script downloads that URL and hashes it, because a host's generated tag
archive is not byte-identical to a local `git archive`; `GIKH_TARBALL_SHA256` gives it directly. It builds from source with the Swift of the installed Xcode
(`swift build -c release --product gikh --disable-sandbox`) and installs `bin/gikh`. It needs
Xcode at build time and nothing from Homebrew. Its `test do` block runs `gikh --version` and a
`to-yiddish`/`to-english` round trip of a two-line file.

### 1.4 Versions

- One version number, `GikhCore.version`, printed by `gikh --version`; the release tag of the
  repository is the same number (SwiftPM needs a semantic-version tag). The first release is
  `0.1.0`.
- The formula's version is the tag's. A project pins the package with `from: "0.1.0"`; brew
  upgrades the command on its own schedule. A mismatch is allowed. `gikh to-yiddish`,
  `to-english` and `to-hybrid` with `--project <dir>` warn, and only warn, when a
  `Package.resolved` in `<dir>` or in one of its `.xcodeproj`/`.xcworkspace` pins another version
  of the package (identity `gikh`). Not covered: `gikh fmt`, `verify` and the others (they take
  no project directory), and a project whose packages were never resolved. This is the cheap
  place; a check in the plugin cannot see the Homebrew `gikh` (choice C10).

### 1.5 The release repository

SwiftPM clones the whole repository at the tag, so tagging this repository would ship everything
in it: `evidence/` (with session data), `Tests/`, `tasks/`, the decision log, the example apps
and the viewer, which the user ruled are not published (D-0150 item 4). The release is therefore
a **separate repository whose history holds only release commits**, generated by
`scripts/release/local-release.sh` from an allow-list of tracked files:

- `Package.swift`, rewritten without the test target `GikhCoreTests` (SwiftPM refuses a root
  package whose target directory is missing, which would break the formula's build);
- `Package.resolved`, `Sources/` (`CIndexStore`, `GikhCore`, `gikh`, the wrapper modules and the
  umbrella), `Plugins/`;
- a `LICENSE` when the repository has one (it has none: the user chooses, choice C13);
- a generated `README.md` and `docs/install.md` rendered with the public values.

The lexicon and the wrapper manifest are compiled into `GikhCore`, and the plugin reads nothing
from the package tree, so `lexicon/` and `bibliotek/` are not shipped. The release commit names
its source commit. The tree is scanned for private data before it is tagged. Today: 109 files and
a 382 KB tarball, against 2890 files and 9.9 MB before. WR.7 checks the tree;
`scripts/release/release-build-proof.sh` builds it the formula's way and builds both proof
projects against it.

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

with `Sources/hello/*.gikh` and nothing else, and `sources: ["."]` in the target (SwiftPM does not
count `.gikh` files as sources). `swift build` and `swift run` work as usual.

**An XcodeGen app project** (`project.yml`, generated with `xcodegen generate`, built with
`xcodebuild … -skipPackagePluginValidation`): the package under `packages:`, the wrapper
products under the target's `dependencies:`, the plugin under `buildToolPlugins:`, and
`EXCLUDED_SOURCE_FILE_NAMES: "*.gikh"` so that Xcode does not try to compile `.gikh` files
itself. The exact lines are in `docs/install.md`.

**Writing the code.** Write Swift as usual (Mode A), convert it with
`gikh to-yiddish english/ -o Sources/<Target>/ --project . --module <Target>` (SwiftPM; `-o
Sources/` for XcodeGen), then build. `gikh to-english` gives the English back. The project
dictionary `לעקסיקאן.yaml` is read and gets entries only when a name needs one; it accepts only
lexicon words, so a name with a word the lexicon lacks stays English and is reported, and the
author renames it. `docs/install.md` §7 lists the known limits: names that must stay English but
are translated (`main` of a custom entry point, `CodingKeys`, ArgumentParser option names,
SwiftData `@Model` names), wrapper gaps and their English-name workaround, and that a
`to-english`/`to-yiddish` round trip undoes that workaround.

## 3. The public install instructions

`docs/install.md`, written for a stranger who has a Mac with Xcode, Homebrew and XcodeGen:
install the command, add the package to a SwiftPM project, add it to an XcodeGen project, the
write-convert-build loop, every project setting and build flag with its reason, the module list
with what each module brings, troubleshooting (the first build, the plugin trust prompt in the
terminal and in the Xcode window, `gikh compile` from Homebrew), and the known limits (§2). It contains four tokens (`@GIKH_PACKAGE_URL@`,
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
`evidence/WR/acceptance/`: the five projects' sources (`.gikh`, `project.yml`/`Package.swift`,
`לעקסיקאן.yaml`, no build products), `STATUS` and `BUILD-LOG.md` (the session's own words), the
list of products the session built, a count of Latin-letter names left in the `.gikh` files, and
two derived files:

- `rebuild.tsv`: each program rebuilt by the collector from the collected sources in a fresh
  directory with a fresh derived-data directory (`xcodegen generate`, `xcodebuild build`):
  result, product, time, plugin outputs, and the sha256 of the source tree, which WR.6 compares
  with the committed sources.
- `facts.json`: facts derived from **every** session transcript of the run (main session and
  teammates; found under the Claude projects directory of the run's working directory) and from
  Homebrew at collection time: the transcripts' count and sha256s, tool calls by name, the `brew`
  commands from `tool_use` inputs, counts of reads of this repository and of the package
  checkout's `Examples/`, `evidence/`, `Tests/`, `tasks/` and `DECISIONS.md`, `brew list
  --versions gikh`, the install receipt's tap and time, and whether the tap's formula downloads the
  run's tarball.

### 4.1 Privacy

**No transcript and no terminal log is committed**: Claude Code puts the user's email address into
every session transcript, and both hold the account name, session ids and temporary paths. The
collector stages everything outside the repository and runs `scripts/release/privacy-scan.py` over
it: the account name (also inside `-Users-<acct>-` encodings), the home path, the git user's name
and email, the host name, any email address outside `example.invalid`/`example.com`/`example.org`/
`anthropic.com`, UUIDs, per-user temporary paths and any `/Users/<x>` or `/home/<x>` path. On any
finding it writes nothing and exits 1; nobody edits the evidence by hand. WR.5 runs the same scan
over the public WR files and WR.7 over the release tree.

Screenshots of the four GUI apps are taken by the orchestrator, looked at, then committed
(task 0192).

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
| WR.5 | The public documents are fit to publish: the rendered `install.md` has no token left and names only products that exist; the spec quotes no line and no identifier of `Examples/*/Sources`; no public WR file holds anything private | text checks; `privacy-scan.py` over `docs/release*.md`, `docs/install.md`, `release/`, `scripts/release/`, `evidence/WR/` |
| WR.6 | The acceptance run succeeded: five projects with only `.gikh` sources, taking the package by its release URL, were rebuilt from exactly the committed sources in a clean directory with the plugin (four `.app`s, one executable); `gikh` was installed from the run's tap after the run started, from the run's tarball, and a session ran `brew install`; no session transcript reads this repository or the package checkout's `Examples/`, `evidence/`, `Tests/`, `tasks/`, `DECISIONS.md`; `STATUS` is `DONE` | reads only committed files: `evidence/WR/acceptance/{projects,rebuild.tsv,facts.json,release.env,STATUS}` |
| WR.7 | The release is trimmed: tag and tarball hold the same files, only the allow-list of §1.5, none of the excluded paths, `Package.swift` without a test target, the source commit named, the formula's sha256 the tarball's, nothing private. A missing LICENSE is reported, not failed | `local-release.sh` in a temporary directory, then `git ls-tree`, the unpacked tarball and `privacy-scan.py` |

WR.1–WR.5 and WR.7 are the lane's; WR.6 passes only after the orchestrator's acceptance run.
`scripts/release/release-build-proof.sh` (not a check: it takes about five minutes) runs the
formula's `install` and `test` steps by hand on the unpacked trimmed tarball and builds both proof
projects against the trimmed repository by `file://` URL; WR.4 does the same through Homebrew.

## 6. Choices for DECISIONS.md

- **C1. The plugin runs the package's own `gikh`, built from source** (§1.2). Alternatives: a
  `gikh` on `PATH` (breaks in Xcode and without Homebrew), a binary artifact bundle (needs a
  publishing pipeline). Consequence: the build never consults the Homebrew `gikh`; the only
  version check is C10's warning.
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
- **C9. The session under test is told not to read this repository**; WR.6 checks every session
  transcript of the run (as derived counts in `facts.json`) for this repository's paths and for the
  package checkout's `Examples/`, `evidence/`, `Tests/`, `tasks/` and `DECISIONS.md`. The machine
  is shared, so this is a rule and a check, not a wall. With the trimmed release (C11) the
  checkout no longer holds those directories at all.
- **C10. The version-skew warning lives in `to-yiddish`/`to-english`/`to-hybrid --project`**
  (§1.4): it reads the project's `Package.resolved` and warns on a different pinned version. Not
  in the plugin (it cannot see the Homebrew `gikh`), not in `gikh --version` (it has no project),
  not in `fmt`/`verify` (no project directory; open).
- **C11. The release is a separate trimmed repository** generated by `local-release.sh` (§1.5),
  not a tag of this repository, whose history holds `evidence/`, the decision log and the
  example apps. Proposed by the review (F2).
- **C12. Acceptance evidence is derived, never raw** (§4.1): no transcript or terminal log is
  committed; the collector refuses private data instead of anyone scrubbing by hand; WR.6 reads
  only committed files and ties products to sources by a clean rebuild.
- **C13. No LICENSE has been chosen.** The release carries one when the repository has one; WR.7
  reports its absence. The user chooses it before anything is published; the formula then gets a
  `license` stanza.
- **C14. The Xcode requirement is 27.2** in both the formula and `docs/install.md` (they said
  27.0 and 27.2); only 27.3 has been tested.
- **C15. `gikh compile` from Homebrew stays as it is and is documented as not working** for
  programs that import a wrapper module; it prints a second note saying what works instead. Its
  first note still names `swift build --product ביבליאָטעק`, because the locked check W04.11
  requires that text; changing it goes through the lock process with C3. Hiding `compile` and the
  internal subcommands from the public help (review F6) is open.

## 7. Local proof against the real release

Each place that changes at publication is a value passed to `local-release.sh` and
`render-install.sh`, never an edit of the documents:

| Place | Local proof | Real release |
|---|---|---|
| package URL | `file://<scratch>/gikh.git`, the trimmed one-commit release repository (§1.5), tagged | the public git URL of the release repository (not this one), tag `0.1.0` |
| formula `url` and `sha256` | `file://<scratch>/gikh-0.1.0.tar.gz` and its hash | the tag's source tarball on the host; `GIKH_TARBALL_URL` makes `local-release.sh` download it and hash the download |
| `docs/install.md` in the release | rendered with `example.invalid` placeholders | `GIKH_PACKAGE_URL`, `GIKH_TAP`, `GIKH_TAP_URL` |
| LICENSE | none (WR.7 reports it) | the user's choice (C13) |
| tap | `brew tap gikh/local <scratch>/homebrew-gikh` (a local git repository) | `brew tap <owner>/gikh` (a public `homebrew-gikh` repository) |
| `homepage` | `https://example.invalid/gikh` | the repository's page |
