# Review 17: D-0075, a lock change to check W07.8 (task 0106, H2)

**Reviewer:** reviewer-locks (claude-opus-5-5). I am independent of the change's author (tests-0106) and of the script's author (tests-w07, retired).

**Change reviewed:** `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/tests-0106/lockchange/W07.8.sh`, with diff `W07.8.sh.diff` beside it. It changes one condition in `reachable_params` (step 4, the D-0061 item 2 mirror) and its docstring.

**Method.**
- Read-only, apart from this file. I made no jj or git writes, and I ran no build.
- The parts of the step-4 Python that I used were taken unchanged from the locked file and from the proposed copy.
- I ran them on copies under `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/reviewer-locks/`:
  - `head/` and `mut/` each hold `bibliotek/` and `Sources/ביבליאָטעק/`;
  - the extracted heredocs are `step4-orig.py` and `step4-new.py`;
  - the probes are `probe.py`, `probe2.py` and `mut.py`.
- I read D-0074, the H2 sections of `evidence/W07/0106-tests-report.md` and `evidence/W07/review-3.md`, and `evidence/handoffs/tests-w07.md` §"What I suspect".
- `df -h` showed 16 GiB free on the data volume.

## 1. Hashes

| File | SHA-256 |
|---|---|
| `scripts/checks/W07.8.sh` at head (before) | `6815695b71d4b1369d87bef878cba9ef97e87ec5dce1489dd70025cc4a60b052` |
| `Tests/tests.lock` entry for it | `6815695b71d4b1369d87bef878cba9ef97e87ec5dce1489dd70025cc4a60b052` (identical) |
| author's `W07.8.sh.orig` | `6815695b…b052` (`cmp`: identical to head) |
| proposed `W07.8.sh` (after) | `e8c3ba5ab1d1c17a1827c57b2d6f813ed8ad6e937daaed954ecf02c8263ef745` |

- The file was last changed in `6865bd9`.
- `python3 -I scripts/testlock.py verify` gives `lock: 702 locked file(s) verified`.

## 2. My own diff

`diff scripts/checks/W07.8.sh <proposed>` shows two hunks, both inside `reachable_params` (old lines 478 and 482):

```
478c478,479   docstring: "...has a function type that is not an @autoclosure (task 0106, H2: an autoclosure takes no
              trailing closure)."
482c483,484   ... is_function(strip_attrs(p).split(":", 1)[1].split(" = ")[0])
                  and "@autoclosure" not in strip_attrs(p).split(":", 1)[1])
```

- The file grows from 757 to 759 lines.
- Every other line is byte-identical. That covers steps 1–3, 5 and 6, the floors, and the header.
- `patch` applied to a copy of the locked file reproduces the proposed file exactly (`cmp` OK). No `.rej` file.
- There are no CRs, the final newline is kept, and there are no non-ASCII or control characters in the changed lines.
- `bash -n` passes, and the extracted step-4 heredoc parses with `ast.parse`.

## 3. Is it exactly D-0074 item 4?

D-0074 item 4: "an `@autoclosure` parameter is never a trailing closure. With a default it is reachable through the default."

The new condition matches it exactly:
- it narrows only the trailing-closure branch;
- the default branch (`\s=\s`) and the label-equality branch (`e == "_"`, `split()[0] == e`) are untouched, so an autoclosure with a default, and `wrappedValue` (StateObject's `init(wrappedValue thunk: @autoclosure @escaping …)`), stay reachable.

Nothing else is changed.

## 4. Does the condition take effect, or does `strip_attrs` make it dead code?

It takes effect.
- `strip_attrs` is `re.sub(r"^(@[\w.:]+(<[^>]*>)?(\([^)]*\))?\s+)*", "", p)`. It is anchored at the start of the **parameter** text, so it removes attributes before the label (such as `@ViewBuilder`), never inside the type after the colon.
- `@autoclosure` always sits after the colon. It therefore survives into `strip_attrs(p).split(":", 1)[1]`, where the new test sees it.
- The old bug was in `is_function`. Its leading `re.sub(r"^(?:@\S+…\s+|sending\s+|…)*", …)` strips `@autoclosure` from the type, so `@autoclosure () -> V` counted as a function. `is_function` is unchanged; the new condition is a separate conjunct.

**Real parameter texts.** `probe.py` classified every `@autoclosure` parameter in the 17 configured interfaces plus the generated library. For each one it records whether it is last, whether the autoclosure is top-level, whether it has a default, `is_function`, and whether `strip_attrs` kept the text.

```
last=False topLevelAutoclosure=True default=False is_function=True strip_attrs_kept_text=True: 32
last=False topLevelAutoclosure=True default=True  is_function=True strip_attrs_kept_text=True: 12
last=True  topLevelAutoclosure=True default=False is_function=True strip_attrs_kept_text=True: 24
```

- `strip_attrs` never touched the `@autoclosure` in any of them.
- Among the 24 last-parameter cases, the only inits and subscripts (the only kinds `reachable_params` is called for) are:
  - Swift `Dictionary.subscript(key: Key, default defaultValue: @autoclosure () -> Value)`;
  - its wrapper `״גיך.swift:342` `subscript(_ key: Key, געוויינטלעך defaultValue: @autoclosure () -> Value)`;
  - SwiftUICore `StateObject.init(wrappedValue thunk: @autoclosure @escaping () -> ObjectType)` and an internal `init(wrappedValue thunk: …)`. These stay reachable through the `wrappedValue` label.
- The rest are functions: `appendInterpolation(_:default:)`, `draggable`, `copyable`, `callAsFunction`, `log`, `withObservationTracking`.

**Mutations on `reachable_params` itself** (`mut.py`, old against new):

```
Dictionary shape (wrapper)                       old=True  new=False
autoclosure only, init                           old=True  new=False
escaping autoclosure last after _                old=True  new=False
autoclosure escaping order                       old=True  new=False
autoclosure with default                         old=True  new=True
plain closure last                               old=True  new=True
ViewBuilder closure last                         old=True  new=True
optional closure last                            old=True  new=True
autoclosure NOT last, closure last               old=False new=False
same label autoclosure (wrappedValue)            old=True  new=True
hypothetical nested autoclosure in closure type  old=True  new=False
non-function last                                old=False new=False
```

Every row matches D-0074 item 4 except the last-but-one. That row is a hypothetical function-typed last parameter whose own parameter is an autoclosure: `(@autoclosure () -> Int) -> Void`.
- The substring test calls it unreachable, which is narrower than the decision.
- No such parameter exists in any configured interface or in the library (all 68 occurrences above are top-level).
- The generator's model uses the same substring (`InterfaceReading.swift:808`, `isAutoclosure: type.contains("@autoclosure")`), so the check and the generator agree.
- I record this as a note, not a fix. A precise form would test only the type's leading attribute run.

## 5. Which states of script × library pass?

The mirror rule is "the attribute is present **exactly** when (a) or (b)". So step 4 fails both on a missing attribute and on one without reason. I ran the step-4 heredoc on `head/` (the library as committed) and on `mut/` (the same library with `@_disfavoredOverload ` removed from `״גיך.swift:342` only, which is the H2 fix as the 0106 report describes it: "exactly one line of the library changes").

| | library at head (attribute on :342) | library after the H2 fix |
|---|---|---|
| locked script | passes (0 offenders) | **fails**: `1 attribute missing: Sources/ביבליאָטעק/״גיך/״גיך.swift:342 (reachable without a Yiddish label)` |
| proposed script | **fails**: `1 attribute without reason: Sources/ביבליאָטעק/״גיך/״גיך.swift:342` | passes (0 offenders) |

**The changed script does not pass at the current head, and it must not.**
- At head, the generator does not yet exclude autoclosures. `Sources/GikhCore` uses `isAutoclosure` only to write `()` in the forwarding call (`BibliotekGenerating.swift:418`).
- So the attribute at :342 is, under D-0074 item 4, an attribute without reason.
- **Consequence for applying:** the lock change and the H2 implementation must land in the same merge. In any order where only one of them lands, `check.sh` fails W07.8.
- The locked W07_10_Autoclosure tests (3 cases plus the run test) fail at head for the same reason, by design.

## 6. Does it weaken any other assertion? Counts before and after

The other steps are byte-identical (§2). Step 4's counts, from the script's own output line and `mirror-result.txt`:

| Count | locked × head | proposed × head | proposed × fixed | floor |
|---|---|---|---|---|
| forwarding declarations | 691 | 691 | 691 | 550 |
| computed properties | 245 | 245 | 245 | 200 |
| carry the attribute | 125 | 125 | 124 | — |
| reachable without a Yiddish label | 63 | **62** | 62 | 40 |
| wrap a disfavored original | 62 | 62 | 62 | 62 (exact) |
| disfavored originals / interfaces read | 848 / 17 | 848 / 17 | 848 / 17 | 700 |
| manifest: unsupported-feature all-disfavored / 22-class | 0 / 0 | 0 / 0 | 0 / 0 | — |

- Exactly one wrapper leaves the reachable set: the Dictionary subscript.
- No sweep goes vacuous, and every floor keeps its margin.
- I dumped the originals' own reachability (the `overloads` map, 11 794 keys) with both versions. Exactly one entry differs: `('Dictionary', 'subscript', ('_', 'default')) [(False, True)] → [(False, False)]`.
- That original is not disfavored, so the manifest judgement (which only looks at all-disfavored symbols) is unchanged.
- The manifest sub-check is still 0/0, as it was before this change. This is my predecessor's standing doubt (it judges nothing on the fixed library), not something this change causes.

## 7. Is the same bug in another locked file?

- **`Tests/GikhCoreTests/W07_9_Mirror.swift`: no lock change needed.**
  - The bug there is an *absence*. The tests-w07 handoff says "`W07_9_Mirror` has no autoclosure case. Add one…".
  - The suite tests the generator through the fixture `Tests/Fixtures/W07/review2/mirror/`, and that fixture contains no `@autoclosure`. A grep over `Tests/Fixtures` finds the word only under `Tests/Fixtures/W07/t0106/autoclosure/`, so no existing assertion contradicts D-0074 item 4.
  - The missing case is now covered by the new, already-locked `W07_10_Autoclosure.swift` (subscript, autoclosure-only init and escaping autoclosure cases without the attribute; the default and ordinary-closure cases with it).
  - The file's header comment (lines 10–14) states the rule without the autoclosure exception. That is prose, not an assertion, and does not justify a lock change on its own.
- **No other locked reimplementation of the step-4 rule.** A grep for `is_function|reachable_params|trailing closure` over `scripts/` and `Tests/GikhCoreTests/` finds only W07.8.sh, W07_9_Mirror and W07_10_Autoclosure.
- **W07.8 step 3 (the sweep) has its own copy of the trailing-closure rule.** It sets `is_fn = "->" in ptype` and accepts `last and is_fn`, so it too treats an autoclosure-last parameter as a trailing closure.
  - It scans initializer wrappers only, and the library has no init wrapper with an autoclosure last parameter (§4). Today it selects nothing extra.
  - Even when it does, over-inclusion in a sweep cannot hide a defect: the call would be attempted, and could only fail spuriously.
  - So it is not a weakness, and it does not block this change. It is a latent inconsistency with D-0074 item 4.
- **W07.8's header (lines 27–28)** still says "or is the last parameter and a function". The author left it alone deliberately to keep the diff to the rule.

## 8. Findings

1. The change is exactly D-0074 item 4 and nothing more. The docstring and one conjunct changed; every other byte is identical; the patch reproduces the file.
2. The new condition is live, not dead code. `strip_attrs` only strips attributes before the label; the old bug was `is_function` stripping `@autoclosure`. The change removes exactly one declaration from the reachable sets, both the wrapper's and the originals': the Dictionary subscript.
3. The proposed script **fails at the current head** ("attribute without reason", `״גיך.swift:342`) and passes once the generator's H2 fix has regenerated the library. The locked script fails after that fix. This is correct under the "exactly when" rule. **The lock change must be applied in the same merge as the H2 implementation.**
4. No count drops below its floor and no sweep goes vacuous. Reachable goes 63 → 62 (floor 40); all other counts are unchanged.
5. No other locked file needs a lock change for H2. W07_9_Mirror has no autoclosure case and no contradicting assertion, and the new W07_10_Autoclosure covers it.
6. Notes, not blockers. These are cheap to fold into the colour-independence lock change to W07.8 that is coming next:
   - (a) the header lines 27–28 could say "a function that is not an autoclosure";
   - (b) step 3's `last and is_fn` could exclude `@autoclosure` the same way;
   - (c) the substring test treats a hypothetical nested `(@autoclosure …) -> …` closure as unreachable, as the generator does.

**What the decision record (D-0075) should say:**
- the bug: `is_function` strips `@autoclosure`, so an autoclosure last parameter counted as a trailing closure;
- the one-conjunct fix, and the before/after hashes above;
- that step 4's reachable count drops 63 → 62 (the Dictionary subscript);
- that the change lands together with the H2 implementation, because each without the other fails W07.8;
- that W07_9_Mirror needs no change.

VERDICT: APPLY
