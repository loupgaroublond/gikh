# Review 27: proposed lock change P1 to P4 (tasks 0147, 0153)

Reviewer: independent; did not write the proposal. Date: 2026-12-02 (UTC). Workspace at `488b7799`.

- Proposal: `evidence/W09/0147-proposed-lock-change/sil_parity.py.patch` (SHA-256 `094ce3ee…`) and
  `parity.sh.patch` (`333571a0…`), described in `evidence/W09/0147-0153-diagnosis-report.md` §5.
- Locked files today: `scripts/examples/sil_parity.py` `bc91f2e3…`, `scripts/examples/parity.sh` `63ea9035…`.
- Corrected patches from this review: `evidence/W00/review-27/sil_parity.py.corrected.patch`
  (`e733eba0…`; the file becomes `de898229…`) and `parity.sh.corrected.patch` (`2591f241…`; the file
  becomes `dab203f8…`). Both apply to the locked files with `git apply`.
- No locked file was changed in the workspace (`cmp` against the copies taken at the start;
  `python3 -I scripts/testlock.py verify`: 1104 files verified at the end).

## 1. Summary

The four artefacts are real; each was reproduced on a tiny program. The author's numbers are
confirmed through the real runner. P1 and P4 hide nothing I could construct. P2 and P3 as written
each hide real differences, and P3's code does not do what its own comment says. The corrected
patch closes every hidden case but one, and leaves the three apps at exactly the same lines.

| | Verdict | Required change |
|---|---|---|
| P1 | apply | none |
| P2 | apply with changes | map a wrapper's opaque type to its original's instead of masking every foreign one |
| P3 | apply with changes | bound the tolerance by count; count only `[transparent]` generators; record that default values are not compared |
| P4 | apply | none required; one optional fallback |

## 2. Method

- **Runner.** A scratch copy of the tree (no `.build`), `git init` and one commit for the runner's
  fingerprint, patches applied, `swift build -Xswiftc -warnings-as-errors` (exit 0), then
  `NO_COLOR=1 GIKH_MODE_A_DIR=… scripts/check.sh --only <id>` for six checks. Done twice: with the
  proposed patches (`evidence/W00/review-27/runner/`) and with the corrected ones (`runner-corrected/`).
- **Tiny harness** (`evidence/W00/review-27/cases/`, `mk.sh`). Module `Orig` plays the SDK, module
  `Wrap` plays the library (`@_transparent` wrappers, built for macOS 13), and the app exists in
  Mode A (`import Orig`) and Mode C (`import Wrap`). The SIL commands are those of `parity.sh`.
  Each case ran through the locked helper, the proposed one and the corrected one.
- **Real library** (`mkreal.sh`): hand-written Mode A / Mode C pairs compiled against the built
  ביבליאָטעק, for the specialisation thunk and the planted differences of the helpers' self-tests.
- All results: `evidence/W00/review-27/cases-results.txt`; per case the sources and the reports of the
  proposed and corrected helper.

## 3. Runner results (item 4) and `parity.sh` (item 5)

LOCK and LOCK-AFTER fail in the copy, as expected (the two patched files; "cannot list commits
since the pinned base" because the copy has no history).

| Check | Proposed patches | Corrected patches | Author's claim |
|---|---|---|---|
| W09d.11 | FAIL, 11 lines (1282 references on 271 lines) | FAIL, 11, the same lines | 11: confirmed |
| W09a.11 | FAIL, 17 lines (1164 on 252) | FAIL, 17, the same lines | 17: confirmed |
| W09e.11 | FAIL, 11 lines (1543 on 354) | FAIL, 11, the same lines | 11: confirmed |
| W09e.12 | PASS (20 tables, 77 entries) | PASS | passes: confirmed |
| W09a.12 | PASS (102 tables, 261 entries) | PASS | passes: confirmed |
| W09d.12 | PASS (37 tables, 135 entries) | PASS | passes: confirmed |

P3 leaves out 11 / 66 / 8 references (swiftdata / cli / viewer) in both versions. The corrected
helper maps 23 / 0 / 20 wrapper opaque types to their originals. swiftui and charts were not run
(compiler crash, task 0151).

`parity.sh.patch` is correct shell. `bash -n` passes, and the changed path ran in all six checks.
Also exercised:

- The failure path: with an `xcrun` shim that fails on `-emit-silgen`, `check-11.sh viewer` ends with
  `Mode C's raw SIL could not be emitted: Main.swift:1:1: error: planted failure …`, exit 1.
- The floor guard is untouched: `W09_PARITY_FLOOR=5` alone exits 1 with its message; with
  `W09_SELF_TEST=1` the run prints the NOTE and exits 3.
- One inefficiency: the proposal compiles the raw SIL for check 12 too, which never reads it. The
  corrected `parity.sh` patch compiles it only for `resolution` (optional; saves one compile per
  W09x.12 run).

## 4. P1: thunk prefixes

**What it does.** Strips `back deployment thunk for ` and `generic specialization <…> of ` from the
start of a demangled name.

**Artefact: real.** Reproduced with a `@backDeployed` function called through a wrapper built for
an older target (`art`), and with `text.unicodeScalars.indices` through the real library
(`real-spec`: Mode C reaches `generic specialization <serialized, String.UnicodeScalarView> of
Collection.indices.getter`). The locked helper reports both; the patched ones do not.

| Case | Locked | Proposed | Corrected |
|---|---|---|---|
| `p1-wrong-thunk`: the wrapper forwards to another back-deployed function | reported | reported (`Orig.now()` against `Orig.then()`) | reported |

Checked on strings: the prefix is stripped only at the start of a name. `back deployment fallback
for`, `dispatch thunk of`, `reabstraction thunk helper`, `function signature specialization` and
`partial apply forwarder for` are not touched. A specialisation whose type list nests more than one
level deep is not stripped, so it stays reported (the safe direction).

**What it could hide.** Two specialisations of one function for different types compare equal. Mode A
is compiled without optimisation and names the generic function, which carries no type either, so
nothing is lost against what Mode A shows.

**Verdict: apply as proposed.**

## 5. P2: opaque result types

**What it does.** Every `<<opaque return type of X>>.N` becomes `<<opaque>>` unless `X` starts with `App.`.

**Artefact: real.** Reproduced (`art`, lines 4 and 5): only the closure's name differs.

| Case | Locked | Proposed | Corrected |
|---|---|---|---|
| `p2-wrong-modifier`: wrapper `פּאַד` forwards to `frame()` | reported | reported on the call's line (2 of 3 lines) | reported (3 lines) |
| `p2-swapped`: two library opaque types swapped, no call differs | reported | **HIDDEN** (exit 0) | reported |
| `p2-app-opaque`: the app's own opaque types swapped (extension of a library type; static; method) | 3 lines | **1 line: the extension and the static are HIDDEN** | 3 lines |
| `p2-property`: wrapper property with an opaque type (artefact) | reported | not reported | not reported |
| `real-h1b`: the planted overlay overload (see §8) | reported | reported | reported |

**Must fix 1.** "Unless X is the app's" is tested with `inner.startswith("App.")`. The app's
`extension View { func card() -> some View }` demangles as `(extension in App):…` and a static as
`static App.…`, so both are masked. An app extension on `View` is the commonest SwiftUI idiom.

**Must fix 2.** Two different library opaque types compare equal whenever the calls on the line are
the same. The locked helper's report of that case is not a real detection (it reports every such
line), but the proposal removes the signal for good.

**Robustness.** The scanner closes at the first `>>`, so `f<A>(Optional<Array<A>>)` leaves
`) -> some>>.0` behind. That shows as a false difference, not a hidden one.

**Narrower rule (in the corrected patch).** No masking. The wrapper's own body says whose opaque
type it has: a `[transparent]` definition outside the app, with an opaque result, whose body calls
exactly one declaration with an opaque result, is mapped to that declaration. The bodies are in
Mode C's canonical SIL because the wrappers were inlined from them. An opaque type that is not
mapped is compared by name, so it is reported, never hidden. The scanner ends a type at the `>>.N`
that closes its own opener. Cost on the three apps: none (same 11 / 17 / 11, same lines and
references).

**Verdict: apply with changes — the mapping of the corrected patch instead of the mask.**

## 6. P3: redeclared default arguments

**What it does.** `parity.sh` also emits Mode C's raw SIL. For each line, the references made by
the bodies of the default-argument generators called there are collected. A reference that only
Mode C has on that line is dropped, however often it occurs, if its name is among them.

**Artefact: real.** Reproduced (`art`, lines 6 and 7; `real-h1` with the real library).

| Case | Locked | Proposed | Corrected |
|---|---|---|---|
| `p3-wrong-original`: the wrapper calls `other` instead of `load`, default used | reported | reported | reported |
| `p3-surplus-call`: the wrapper also calls `log()` | reported | reported | reported |
| `p3-twice`: the wrapper calls the original twice | reported | reported | reported |
| `p3-hardcoded-static`: the wrapper also passes `.low` | reported | reported | reported |
| `p3-hardcoded`: the wrapper ignores `label` (default `""`) and passes `"oops"` | 3 lines | **2 lines: line 3 is HIDDEN** | 3 lines |
| `p3-sdk-generator`: Mode C calls an original directly; a wrapper on the same line makes a surplus `Prio.high` | reported | **HIDDEN** (exit 0) | reported |
| `p3-wrong-default`: the wrapper's default is `.low`, the original's `.high` | reported, but so is every correct default | **HIDDEN** | **HIDDEN** |

**Must fix 1 (count).** The tolerance is by name. A wrapper that drops a defaulted parameter and
passes its own string literal makes one more `String.init(_builtinStringLiteral:)` than the
generator does, and the proposal drops both. Narrower rule: drop at most (what the generators
called on the line make) × (the number of canonical functions that hold the reference on that
line). The factor covers the author's reason for not counting (a property's initial value is
inlined into every initialiser). On the three apps only four lines need the factor
(`Workspace:45`, `Commands:10`, `:139`, `:180`); the result is unchanged.

**Must fix 2 (code against comment).** The docstring says a generator counts "when it is not the
app's own and is [transparent] (the SDK's are not)". The code only tests `sym in sil.functions`.
Mode C's SIL holds bodies of SDK generators that are not transparent (swiftdata 21, cli 5, viewer
6), and those are called, not inlined. The corrected helper records which definitions are
`[transparent]` and requires it.

**Residual, to be recorded.** A redeclared default with another value than the original's is not
seen. It was not seen before either: a correct and a wrong default both failed. No narrower rule
exists in this helper, because the SDK generator's body is not in Mode A's SIL (probed with `-O`:
the body is inlined and folded, not printed). So W09x.11 does not compare default values, and the
report's T4 (every redeclared default is the interface's text) is what P3 leans on. T4 should be
a task before any app's W09x.11 counts as passed.

**Verdict: apply with changes — the count bound and the `[transparent]` test of the corrected
patch; the decision entry states that default values are not compared and names T4.**

## 7. P4: witness whose getter is inlined

**What it does.** A thunk with no callee that reads a stored property (`struct_element_addr`,
`struct_extract`, `ref_element_addr`) is witnessed by that property's getter, named by its line.

**Artefact: real.** Reproduced for a struct and a class (`p4-art`), and with the real library
(`real-ident`, `Row`).

| Case | Locked | Proposed | Corrected |
|---|---|---|---|
| `p4-default`: the name is not restored, the extension's default witnesses | reported | reported (`outside (extension):Orig.Named.name.getter`) | reported |
| `p4-default-inlined`: the default is a transparent library extension, the type is read through a wrapper | reported | reported (a default is not inlined into the thunk) | reported |
| `p4-other-stored`: another stored property on another line, read through the wrapper | reported | reported (`Main:3` against `Main:4`) | reported |
| `real-cli`: `configuration` and `init?(argument:)` not restored (ArgumentParser) | 2 | 2 | 2 |
| `real-ident`: a class whose `id` is not restored (`Identifiable`'s `AnyObject` default) | reported | reported | reported |

I found no case that P4 hides. The inlined read can only be of a stored property of the conforming
type, and that property is then compared by name and line as before.

**Optional (in the corrected patch).** When the property's getter is not found (a private
property), the proposal falls back to "no callee", and two such thunks compare equal whatever they
read. The corrected helper returns `stored property #T.name (its getter was not found)` instead.

**Verdict: apply as proposed.**

## 8. The helpers' own negative self-tests (item 3)

The planted differences are not in the tree. They lived in the checks author's scratch (the minis
of `evidence/W09/checks-report.md`), and the two defects they used are fixed in the tool since. I
rebuilt them by hand against the real library and ArgumentParser:

| Planted difference | Check | Locked | Proposed | Corrected |
|---|---|---|---|---|
| `real-h1b`: Mode C takes `overlay(_:alignment:)` where Mode A takes `overlay(_:ignoresSafeAreaEdges:)` (task 0110 H1) | .11 | fails | fails; the inlined `Alignment.center` is left out, the two overloads stay | fails |
| `real-cli`: `static let configuration` and `init?(argument:)` under other names | .12 | fails, 2 | fails, 2 | fails, 2 |
| `real-m3`: `lowercased()` for `uppercased()` | .11 | fails | fails | fails |

All still fail as they must. Recommendation: these cases, and the adversarial ones of this review,
become locked fixtures with a check of their own (new files, a tests-first task). Today nothing in
the tree would notice a later change that weakens the helper.

## 9. The three choices of the report's section 9 (item 6)

1. **KEYPATH, STATIC-ON-CONCRETE and SUBSCRIPT-MODIFY are called real.** Agreed. A key path to a
   wrapper is another key path, the static's equality rests on Apple's implementations, and the
   subscript evaluates its default twice. Calling them artefacts would need a tolerance that hides
   exactly the next such pair. The cost is that W09x.11 stays red until T1 to T3 land.
2. **P3 tolerates by name, not by count.** Not agreed (§6). The bounded count costs nothing on the
   three apps and catches `p3-hardcoded`. A strict count without the factor would bring back four
   lines (cli 20, viewer 12, by the list of what P3 drops), and all four are true artefacts.
3. **P2 masks every non-app opaque type instead of mapping through the manifest.** Not agreed, but
   the manifest is not the alternative. Mapping through the wrapper's own body (§5) is exact, reads
   no table, and costs nothing on the three apps. The manifest mapping would need the demangled text
   matched to manifest signatures, a table that can be wrong.

## 10. Should the generator or transpiler be fixed instead (item 7)?

No, for all four classes.

- OPAQUE: a wrapper that returns `some View` has its own opaque type; it cannot name the original's.
- DEFAULT: a wrapper cannot call the original's generator. The only generator form that avoids
  redeclaring is one overload per omitted subset of parameters, which multiplies the library and
  the overload sets. It would also remove the drift risk of redeclared defaults, so it is worth a
  line in T4's task, not a change now.
- THUNK: the library's deployment target is its own business; the thunk reaches the same function.
- 0153: the program is the same; only the helper's reading was short.

The classes the report calls real (KEYPATH, STATIC-ON-CONCRETE, SUBSCRIPT-MODIFY) are rightly left
to the transpiler and generator, and none of the four proposals touches their lines.

## 11. Locked paths the change touches

The decision entry must name:

- `scripts/examples/sil_parity.py`
- `scripts/examples/parity.sh`
- `Tests/tests.lock` (the manifest entries of the two files)

Callers `check-11.sh`, `check-12.sh`, `lib.sh` and the `scripts/checks/W09*.11.sh` / `.12.sh`
wrappers need no change.

## 12. Choices of mine that no decision settles

- The count bound's factor is "functions of the canonical SIL that hold the reference on that
  line". It is an upper bound, not an exact simulation of inlining.
- An opaque type that cannot be mapped is reported, not masked.
- `parity.sh` emits raw SIL only for the resolution check.
- The header comment of `sil_parity.py` is updated to describe P1 to P4 (the proposal left it saying
  defaults are "left out on both sides").

## 13. Not done, and housekeeping

- swiftui and charts: not compared (task 0151).
- P5 and P6 were not reviewed; they are not part of this change.
- `parity.sh` still runs `to-hybrid` without `--target-facts` (review 25, §5). Not part of this
  proposal; it did not matter for these three apps.
- No command was refused. No unexplained failure occurred; nothing was saved under
  `evidence/spurious/`.
- Deleted: the scratch copy's `.build`, the kept SIL of the three apps, every case's build output,
  and a `.build` stub (8 KB) that appeared in the workspace during the final lock verification.
  Afterwards the workspace is 26 MB and the scratch directory 34 MB.
- Files added in the workspace: this report and `evidence/W00/review-27/` (two corrected patches,
  `cases-results.txt`, `cases/`, `runner/`, `runner-corrected/`). Nothing else changed.

VERDICT P1: APPLY
VERDICT P2: APPLY WITH CHANGES — map a wrapper's opaque type to its original's through the wrapper's body instead of masking (corrected patch)
VERDICT P3: APPLY WITH CHANGES — count bound and `[transparent]` test (corrected patch); record that default values are not compared, with T4 as the task
VERDICT P4: APPLY
VERDICT: APPLY WITH CHANGES — apply `evidence/W00/review-27/sil_parity.py.corrected.patch` and `parity.sh.corrected.patch` in place of the proposed patches
