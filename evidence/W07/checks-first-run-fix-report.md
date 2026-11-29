# W07.2.sh: fixes after the first real run

Only `scripts/checks/W07.2.sh` changed (sha256 35a6ca59...). The other six: W07.3, .4, .6, .7 equal `check-scripts-before-implementation.sha256`; W07.1 and W07.5 equal the hashes in the D-0044 amendment report (727c5cf5..., 82c6e1ef...), i.e. the earlier list plus that amendment. Fixtures unchanged since the amendment.

## Diff and why
1. **Hidden group modules (defect 1).** The expected prefix of a wrapper's imports is now `@_exported import <x>` for the group's modules, in order, except a module `x` whose SDK interface header says `-public-module-name P` with P != x. Rules, each enforced by code in the script, not copied from the implementer's diff:
   - the interface is read from the real SDK (`xcrun --sdk macosx --show-sdk-path` joined with the config's `sdk:` path of that module), only for groups with at least two modules (a skip needs a P in the same group); the header is the leading `//` lines only;
   - it fails loudly if the SDK path is unusable, an interface cannot be read or has no header, if P is not a module of the same group, if P is itself hidden, or if a group would import nothing;
   - a module is skipped only for that reason; every other module stays required, in config order, followed by the re-exported groups' compiled names as before. The implementer's helper silently ignored unreadable interfaces (`except OSError: continue`) and skipped on a module whose interface it could not read; mine does not.
2. **Protocol candidates (defect 2).** The client's "first non-generic type" per module is now chosen by one `swiftc -typecheck -swift-version 6 -warnings-as-errors -I <bin>/Modules` probe of up to 40 candidates per module (`func probe_N() { _ = Y.self }` after `import <umbrella>`). A candidate is skipped only for the diagnostic "must be written 'any" (what a protocol with associated types or Self requirements gives; a plain protocol compiles, tested); any other diagnostic fails the check naming the type (so "type missing from the wrapper" is still caught), as does a module whose candidates are all rejected. The real client still uses the same `_ = Y.self` and is built with warnings as errors as before. The pass line of the client step now says how many protocol candidates were skipped.
3. **Fixture location.** `GIKH_SPIKES_DIR` (default `$ROOT/Spikes`) names the directory holding `bibliotek-client` and `bibliotek-implicit`, as W01.1.sh does; a NOTE line is printed when it is set. Needed only to run the check against a tree that does not contain the fixtures yet.

## Pass line (real implementation)
`GIKH_ROOT=.../w07-impl GIKH_SPIKES_DIR=.../w07-checks/Spikes NO_COLOR=1 bash scripts/checks/W07.2.sh`, foreground, exit 0:
`W07.2: the library builds warning-free, every module has a Yiddish name and @_exported imports its frameworks, a client importing only the umbrella builds, and a .gikh with no import line can use the Yiddish stdlib names`
(12 wrapper modules; client: 12 frameworks and 12 Yiddish types, 20 declared re-exports; step 4, the plugin's implicit import, real.) Nothing in the w07-impl tree was written except its `.build`.

## Mutations
On a scratch copy of the real implementation (tar of w07-impl without `.build`, built there; baseline pass line first, copy deleted afterwards), each exit 1:
- SwiftUI wrapper with plain `import SwiftUI` instead of `@_exported import SwiftUI`: "...the first code lines are [import SwiftUI; ...] but config.yaml requires [@_exported import SwiftUI; ...]" (and the requirement shows no SwiftUICore).
- the `@_exported import _באַאָבאַכטונג` re-export dropped from the SwiftUI wrapper (builds): same message form, requirement lists it.
- AppKit wrapper with `import AppKit` instead of `@_exported import AppKit`: same message form.
- `@_exported import SwiftUI` removed, or `@_exported import SwiftUICore` added: the compiler fails first (`swift build ... failed in the root package`), which also shows SwiftUICore must not be required.
- config's SwiftUICore `sdk:` path made unreadable: "cannot read the SDK interface <path> of module SwiftUICore (...)".
- (mock, earlier runs plus this one) a manifest type missing from its wrapper: "the wrapper type ״דאטום2 of module Foundation does not compile as a client: cannot find ...". A mock group whose first type is the protocol `Swift::Sequence` passes with "(1 protocol candidates skipped)"; with the old first-type logic it fails.
- Not shown: a group that would be emptied by skipping (cannot arise unless the only importable module is hidden; the guard is code only).

## How to place and run on the main line
Commit `scripts/checks/W07.1.sh` to `W07.7.sh`, `Spikes/bibliotek-client/` (4 files) and `Spikes/bibliotek-implicit/` (4 files) together with the implementation; then `scripts/check.sh --only W07` runs them with `GIKH_ROOT` set to the repository, which contains the fixtures, so `GIKH_SPIKES_DIR` is not needed there. The check copies the fixtures to a temporary directory, so no `Package.resolved`, `.build` or other file appears under `Spikes/`. Tests/, scripts/ and Spikes/ of both workspaces hold no `.build` or `.swiftpm` after my runs.

## sha256 (`shasum -c evidence/W07/check-scripts-after-real-run.sha256` from the repository root: all OK)
```
727c5cf5e2d845c312a023d81c18a84f255fa7fe353bc035f9c7c6282613f1d8  scripts/checks/W07.1.sh
35a6ca59bef9ee30e3c5de0fdde75e45ea2f41a2c8a759ee0749e7fb5e6b3388  scripts/checks/W07.2.sh
5f2b7231a117e495270c87e86dc2be8a518c8ce6932ff8950d065d5f6de63555  scripts/checks/W07.3.sh
e2fe9d34fb02fef1691d5a0c4ed9473e8bd07d3250ed808f977598f5a5193ee6  scripts/checks/W07.4.sh
82c6e1eff523f54411488b12fbb150d7c422b9f81e0aa1333e6694493e2ef31d  scripts/checks/W07.5.sh
9172eb032fe6c70b52d4d431224974c583e973e2af220319a9cfc03e7b23606c  scripts/checks/W07.6.sh
d5a5ab8aa07f53222bd150904a60ec03dc681131e2c2df65b417d729697603b3  scripts/checks/W07.7.sh
af430b58922a89a00d7ca4b68afad85ef7581d1d69c640230b8ea5ef7c704794  Spikes/bibliotek-client/Package.swift
3a359c0a227bbaa01da5441314661f9f32808d1318d415f00d11117df94cea41  Spikes/bibliotek-client/README.md
d8727003be89569ba225cdde44f7709ef7bd2982f7756ad2ff9bc49cd947736e  Spikes/bibliotek-client/Sources/client/main.swift
cdc44a44fd78bcf507d05842c0bc07518bd5e8a19940769e9a3dbeb52ae31f29  Spikes/bibliotek-implicit/expected-output.txt
690cf0b77480ce325bc7d714775b5ebdb39f8d1e1960668dbc11b331222bdb9e  Spikes/bibliotek-implicit/Package.swift
441e18e966e28c97b832bbad6127fddb03f02431d2b85f12be24a718c4019594  Spikes/bibliotek-implicit/README.md
b8402ec77063f78fe8ef523c1373fc0919eb7a7be7ef48673682cc9f84c390b5  Spikes/bibliotek-implicit/Sources/hello/main.gikh
```

VERDICT: DONE
