# Handoff: tests-w09-btoc (W09 lane L2, B→C tests for P7–P12)

Author: tests-w09-btoc (claude-opus-5-5). Stopped on context size, 2026-11-30 after ~07:10Z.
Workspace: /Users/yankee/Documents/Projects/gikh/.worktrees/w09-btoc-tests (all files below are
NEW files there; nothing existing was changed). Scratch:
/Users/yankee/.claude/jobs/7b2fa5e1/tmp/tests-w09-btoc/ (repo/ = copy of the workspace with a
built .build, sem/ = swiftc semantic checks, py/pos.py = position calculator, gen/ = interface
generation). Brief: docs/w09-test-plan.md §1.1 P7–P12, §2.3, §3 Q5–Q12; rules file
/Users/yankee/.claude/jobs/7b2fa5e1/tmp/common/rules.md.

## 1. What is written

Shared: `Tests/GikhCoreTests/W09Support.swift` (enum W09): fixture loading, keyword table =
W03 table + 3 placeholder rows (didSet נאכן־שטעל, subscript אינדעקסירונג, override איבערשרייב;
W03 already has Self ״זיך and willSet וועט־שטעל — adding them again throws duplicateYiddish),
`dictionaries(manifest:macros:fallbacks:)` built like CompiledBibliotek.modeCDictionaries
(fallbacks = manifest.requirementFallbacks), `dictionariesWithoutNewSections()` (macros: []),
codeLines/expectCodeLines, row()/render() of source-map entries, fallbackRows, insertedRows
(entries with empty gikhText), expectRoundTrip (CToB then compare to fmt'd Mode B, scalars+bytes),
expectMapInvariants (b-to-c §5.1 adapted: empty gikhText allowed = inserted token).

Fixtures `Tests/Fixtures/W09/`:
- manifest.yaml (Kit; protocols Arguments/Command/AsyncCommand/Shape/Modifier/Document/
  Representable/Identifiable/CaseIterable/Collection/Equatable, Window with override draw(_:) and
  plain func offset(x:)=פאררוקונג(רוחב:), Axis enum case; requirement entries with labels). Loads today.
- manifest-refinement.yaml = same + `parents: ["Kit.Command"]` on AsyncCommand and
  `parents: ["Kit.Arguments"]` on Command (does NOT load today: unknownKey parents).
- dictionary5.yaml: macros, selectors: [], plus NEW sections attributes, builtin-labels,
  tuple-labels, implicit-names (does not load today).
- requirements.gikh/.expected (P7 a,b,c), where.gikh/.expected (P7 e), implicit.gikh/.expected
  (P8), builtin-label.*, attribute.*, tuple-label.* (P9–P11).
- held/target/{models,uses}.gikh/.expected, facts.txt (P7 d); held/generator/ (Kit.swift, real
  swiftc 6.4.2 Kit.swiftinterface, config, selection, lexicon) for parents in the generator.

Active suites (compile against today's API; prefix W09_):
- W09_1_RequirementContexts.swift (19 tests) P7 a,b,c,e. At head: guards pass
  (withoutParents…, withoutAManifest…, callsAndReferences…, aWhereClauseOverAProjectType…,
  aMemberTypeThatIsNo…, theWhereFixtureKeepsTheInvariantsAndRoundTrips), the rest fail at the
  intended places (verified: failures are exactly the label/where rewrites, or load of parents).
- W09_2_ImplicitNames.swift (P8), W09_3_BuiltinLabel.swift (P9), W09_4_Attributes.swift (P10 +
  loader rules of all 4 new dict-5 sections), W09_5_TupleLabels.swift (P11). At head almost all
  fail at loading dictionary5.yaml; guards (withoutThe…/withoutImplicit…, theNewSectionsAreOptional)
  pass. Total active now: 19 + 39 = 58 @Test functions (verify with swift test --filter W09_).
Held (Tests/Fixtures/W09/held/, `.swift.txt`, API in each header):
- W09_1_TargetFacts.swift.txt (7 tests): TargetFacts struct (properties, memberwiseTypes, scan,
  text, parse), TargetFactsError.malformed(line:), ModeCDictionaries.targetFacts.
- W09_1_ManifestParents.swift.txt (5 tests): ManifestEntry.parents: [Namespace] (+ init param
  `parents: = []`), text key, generator rule.
- NOT WRITTEN YET: W09_6_FallbackReport (P12). Planned API: `FallbackReportRow {line, column
  (Mode B gikhLine/gikhColumn), fallbackClass: String, task, english, yiddish}`,
  `ModeCFile.fallbackRows` (stored, init default []), `FallbackReport.render([(file, rows)]) ->
  String` (TSV file⟶line⟶column⟶class⟶task⟶english⟶yiddish, no header, `\n`, files sorted by
  UTF-8 bytes then line, column; four source-map escapes). One row per `fallback` map entry;
  yiddish of an inserted label = the Mode B parameter name it precedes. Task: requirement/
  override/enum-case-pattern/variadic → manifest fallbackTasks[class] (table entries: their task);
  dict-5 entries → entry.task; class macro for macro names/labels, macro-argument for
  `arguments: english` members, selector, attribute, builtin-label, tuple-label.
- No scripts/test-counts file yet (add `scripts/test-counts/W09-btoc` = active count).
- No sha256 file, no report yet (draft written, see evidence/W09/btoc-tests-report.md).

## 2. Rules settled beyond the plan (with reasons)
- P7(a) match by full Yiddish signature when the manifest has the requirement; then base AND labels
  English. Label with internal name: replaced. Label without internal name: English label
  INSERTED before it + one space (`body(content אינהאלט: Int)`), so body uses stay valid (real
  cases: SourceDocument init(configuration:), fileWrapper, body(content:), makeNSView). Same base,
  other labels = overload → stays entirely Yiddish (even though the derived base-name table says
  rename; manifest wins) — callers write the Yiddish name. Init requirements take part. Without
  manifest (table only) W04's base-name rule unchanged. A protocol the file declares itself is the
  program's → nothing applies.
- Inserted tokens: source-map entry with EMPTY gikhText at the Mode B position of the token it
  precedes (label) / just after the keyword (P8). Kinds: inserted English label `fallback`, `let`
  `keyword`, Yiddish name `name`, parens `text`. Format unchanged (parser accepts empty field —
  verify). DiagnosticRewriter must skip empty-gikhText entries. Reason: uniform marker "empty
  gikhText ⇔ inserted", no new kind.
- P7(b) parents in manifest (`parents:` last key on type entries, only when non-empty → W07 goldens
  unchanged; checked W07 fixtures have no refining protocols). Transitive, cycle-safe. Generator:
  record inherited types whose module is in a group (Sendable/AnyObject dropped).
- P7(e) where clauses: member component English when it is a requirement type and base is generic
  param / Self / requirement type. BARE first component stays Yiddish: verified with swiftc that
  `where ״אלע־פאלן.Index == Int` compiles, while `Self.״אלע־פאלן` and `ז.״אינדעקס` fail.
- P7(d) prepass file format: see header of W09_1_TargetFacts.swift.txt (`gikh-target-facts 1`,
  `property⟶type⟶yiddish⟶english`, `memberwise⟶type`). Renames: declarations (even if conformance
  elsewhere), self.X and bare X in members of T/extensions (not nested types; shadowing by
  params/locals/closure params respected), memberwise call labels `T(X:)` in any file. Covers
  stored AND computed properties (choice: writes through a get-only wrapper fail). CLI/plugin
  wiring (gikh target-facts …, --target-facts, R13 ordering in SwiftPM and Xcode) is NOT unit
  tested — needs a check script.
- P8: Yiddish names from dict-5 `implicit-names:` (no task; english only error/newValue/oldValue,
  error "not an implicit name"). Insert ` let <Y>` after catch / `(<Y>)` after set/willSet/didSet
  only if the body has a bare reference, excluding nested pattern-less catch bodies, and not if the
  body declares the name (swiftc: `catch let e { let e = 1 }` gives "never used" warning →
  -warnings-as-errors). Byte-exact round trip: believed achievable (C→B removes entries with empty
  gikhText plus the space B→C inserted: label → space after; catch → space before each); NOT yet
  proven by a prototype.
- P9 section `builtin-labels:` (ns #builtin-label): only one-argument subscript calls; skipped if
  the file declares a subscript with that label. P10 `attributes:` (ns #attribute); skipped if file
  declares a type of that name. P11 `tuple-labels:` (ns #tuple-label): key-path components and
  non-call member accesses with a base; not implicit members, not calls; skipped if the file
  declares the name (incl. tuple element labels) or dict 2 has a non-callable entry with that base.
- New dict-5 sections optional (W07_6 locked tests need old files to load). Entries go into
  ModeCDictionaries.macros (no new API needed for P8–P11 → tests active).
- Real data still needed in bibliotek/macros-and-selectors.yaml (escaping, keyPath, offset,
  element, error, newValue, oldValue) and task files for classes attribute/builtin-label/tuple-label
  (fixtures use placeholder tasks 9101–9103).

## 3. Validation so far
- swiftc semantic check (sem/): mock Kit module (Kit.swift → lib/) + every .expected golden
  (requirements, where, implicit, target models+uses) type-checks with Swift 6.4.2; negative forms
  reproduce the app errors.
- Scratch build `repo/` passes `swift build --build-tests -Xswiftc -warnings-as-errors`; W09_
  suites run (results above). NO prototype implementation yet, so expected positive outputs are
  unverified beyond hand calculation (py/pos.py computes columns: C bytes, B scalars).

## 4. Traps
- W03 table already has Self and willSet (see above).
- Most tests fail at load until dict-5/parents are implemented; keep guards on the plain
  manifest / macros: [] so they run at head.
- B→C fallback rename today (ModeCWriter TreeRules.conformance) matches FallbackTable base names
  only; manifest requirement entries are only reachable via requirementFallbacks (init excluded).
- CToB restores only module/fallback entries at their positions, then keywords by table — an
  inserted `let` would become לאז unless removed first.
- W04 locked invariant test forbids empty gikhText, but only on the W04 corpus with W04
  dictionaries (no manifest/dict-5) → unaffected.
- `cat >` without heredoc in Bash hangs (I did that once; killed).
- In W09_4 entry error locations are line 5 (head has 3 lines + section key line).
- Disk was 14 GB free at 06:57Z.

## 5. Next steps
1. Write held W09_6_FallbackReport.swift.txt + fixture (report.gikh covering requirement incl.
   inserted label, override, enum-case-pattern, macro, macro-argument, attribute, builtin-label,
   tuple-label; two-file sort test; escaping test).
2. Build a throwaway prototype in scratch repo/Sources (dict-5 sections, parents, P7 a/b/c/e,
   P8 insert+C→B removal, P9–P11, TargetFacts, report); move held tests in there; iterate until
   all W09 tests pass and `swift test --skip '\.W08_'` stays green otherwise. Fix hand-computed
   expectations only where they are genuinely wrong (record each).
3. Add scripts/test-counts/W09-btoc (active @Test count), write
   evidence/W09/btoc-tests-before-lock.sha256 (shasum -a 256 of every new file, paths relative to
   root), finish evidence/W09/btoc-tests-report.md (rules, commands + output tails, what a wrong
   implementation could still pass, choices for DECISIONS.md), last line VERDICT.

HANDOFF: COMPLETE
