# Task 0183: the test-count files against the whole run

For the orchestrator, to prepare the correction of `scripts/test-counts/` as a reviewed lock change (W00.7 sums the
files and compares with `swift test`). Nothing under `scripts/test-counts/` was edited by this lane except the new
file `T0183-impl` (2, unlocked).

**Source:** the whole `swift test` of task 0183's implementation (workspace `t0183b`, 2026-12-16):
`Test run with 1507 tests in 203 suites passed after 826.019 seconds with 5 known issues.` The count files sum to
**1333** (58 files, `T0183-impl` included). Gap: **174**, the same 174 the tests lane measured at 1411 against 1237.
Per test file the numbers come from `swift test list` of the same tree (1507 tests; each `Suite/test` mapped to the
file declaring the suite; the one free test `versionIsSet()` is the scaffold's, counted under `W00`).

## The gap: test files that no count file counts (174)

| task | tests run | files |
|---|---:|---|
| T0189 | 39 | `T0189_1_FinalForms` 11, `T0189_2_CompoundEntries` 10, `T0189_3_StringEscape` 7, `T0189_4_ReservedKeywordWords` 4, `T0189_5_InvisibleCharacters` 7 |
| T0204 | 13 | `T0204_1_LabelsOfUnwrappedMembers` 8, `T0204_2_MemberwiseCompoundNames` 5 |
| T0205 | 14 | `T0205_1_SurvivingMutants` 14 |
| T0206 | 38 | `T0206_1_CompoundNameCollisions` 8, `T0206_2_BuildFormFinalLetters` 12, `T0206_3_FmtNeverJoinsNames` 6, `T0206_4_InvisibleCharacterLines` 7, `T0206_5_FinalFormMarks` 5 |
| T0210 | 31 | `T0210_1_BuildAgreesWithFmt` 6, `T0210_2_CollisionLines` 6, `T0210_3_FmtOneCallOneProgram` 5, `T0210_4_ProjectDictionaryCollisions` 4, `T0210_5_JoinRule` 8, `T0210_6_FormatterMarks` 2 |
| T0211 | 17 | `T0211_1_Rulings` 9, `T0211_2_StandBackConditions` 8 |
| T0213 | 13 | `T0213_1_SwiftSourcesOfTheTarget` 7, `T0213_2_FactsFilePath` 6 |
| T0222 | 9 | `T0222_1_HarnessLibrary` 9 |
| **total** | **174** | |

So the correction is eight new count files (one per task, the numbers above), no edit of an existing one. Every
existing count file matches the run exactly, with two batches that span several tasks (checked in the history:
`T0186-spelling` 11 = `T0186` 6 + `T0187` 5, commit `7adc36cc`; `T0193-fixes` 28 = `T0193` 8 + `T0194` 6 + `T0197`
14, commits `1414ab05` and `8e87097b`).

## Every count file against the run

| group | count files | count files say | the run ran | gap | test files (tests run) |
|---|---|---:|---:|---:|---|
| T0104 | T0104-fallback-contexts 15, T0104-variadic-fallback 7 | 22 | 22 | +0 | T0104_EnumCasePatternFallback.swift 7, T0104_OverrideFallback.swift 8, T0104_VariadicFallback.swift 7 |
| T0120 | T0120-review-follow-ups 7, T0120-target-declarations 9 | 16 | 16 | +0 | T0120_OwnStaticMembers.swift 2, T0120_QualifiedVariadic.swift 5, T0120_TargetDeclarations.swift 9 |
| T0121 | T0121-add-pound-keyword 1, T0121-review-follow-ups 19 | 20 | 20 | +0 | T0121_1_AuditNextLineClosure.swift 3, T0121_2_AuditTypeSugar.swift 2, T0121_3_AuditEndToEnd.swift 1, T0121_4_ScanTypeSugar.swift 10, T0121_5_AddKeywordException.swift 3, T0121_6_AddPoundKeyword.swift 1 |
| T0124 | T0124-override-inserted-label 2 | 2 | 2 | +0 | T0124_OverrideInsertedLabel.swift 2 |
| T0130 | T0130 29 | 29 | 29 | +0 | T0130_1_OwnExtensionIndex.swift 6, T0130_2_OwnExtensionFormats.swift 4, T0130_3_OwnExtensionSyntactic.swift 8, T0130_4_OwnExtensionAudit.swift 1, T0130_5_ScanIncompleteStore.swift 8, T0130_6_AuditIncompleteStore.swift 2 |
| T0134 | T0134 23, T0134-facts-format 9 | 32 | 32 | +0 | T0134_1_Shadowing.swift 7, T0134_2_OwnProtocolAcrossFiles.swift 5, T0134_3_BuiltinsAcrossFiles.swift 7, T0134_4_MemberwiseExtensionInit.swift 4, T0134_5_FactsFormat.swift 9 |
| T0138 | T0138 17 | 17 | 17 | +0 | T0138_1_HiddenTypeAlias.swift 8, T0138_2_OverlayModule.swift 5, T0138_3_Library.swift 4 |
| T0139 | T0139 10 | 10 | 10 | +0 | T0139_1_PropertyWrapperExtensions.swift 5, T0139_2_PropertyWrapperFamilies.swift 2, T0139_3_Library.swift 3 |
| T0140 | T0140 10 | 10 | 10 | +0 | T0140_VariadicInitializer.swift 10 |
| T0141 | T0141 14 | 14 | 14 | +0 | T0141_OwnNameSyntactic.swift 14 |
| T0145 | T0145 13 | 13 | 13 | +0 | T0145_1_ToHybridComputesFacts.swift 10, T0145_2_Meaning.swift 3 |
| T0146+T0155 | T0146-T0155 23 | 23 | 23 | +0 | T0146_1_AnchorRecord.swift 8, T0146_2_AnchorsLink.swift 5, T0155_1_ImplicitImportsCommand.swift 10 |
| T0151 | T0151 11 | 11 | 11 | +0 | T0151_1_TypeImports.swift 7, T0151_2_Library.swift 4 |
| T0156 | T0156 18 | 18 | 18 | +0 | T0156_1_KeyPathForms.swift 12, T0156_2_KeyPathRules.swift 6 |
| T0157+T0158 | T0157-T0158 33 | 33 | 33 | +0 | T0157_1_ProtocolStatics.swift 9, T0157_2_ProtocolStaticsRun.swift 2, T0157_3_Forms.swift 7, T0157_4_Library.swift 4, T0158_1_ModifyAccessors.swift 5, T0158_2_ModifyRun.swift 2, T0158_3_Library.swift 4 |
| T0163+T0164+T0165 | T0163-T0165 25 | 25 | 25 | +0 | T0163_1_OwnInitializerRuleB.swift 6, T0163_2_OwnInitializerMeaning.swift 8, T0164_OwnNestedSyntactic.swift 6, T0165_LexiconCheckException.swift 5 |
| T0169 | T0169 10 | 10 | 10 | +0 | T0169_1_KeyPathWrapperReport.swift 10 |
| T0183 | T0183 73, T0183-impl 2 | 75 | 75 | +0 | T0183_1_TwinText.swift 22, T0183_2_CallForms.swift 7, T0183_3_Meaning.swift 34, T0183_4_Limits.swift 6, T0183_5_ToolAndRemovals.swift 4, T0183_6_ImplementationChoices.swift 2 |
| T0186 (+T0187 below) | T0186-spelling 11 | 11 | 6 (+5) | 0 | T0186_KeywordTwoLetterForms.swift 6 |
| T0193 (+T0194, T0197 below) | T0193-fixes 28 | 28 | 8 (+6+14) | 0 | T0193_1_ExtensionMembersUnderIf.swift 8 |
| T0214 | T0214 45, T0214-impl 14 | 59 | 59 | +0 | T0214_1_ModelNamesInModeC.swift 45, T0214_2_ImplementationChoices.swift 14 |
| T0227 | T0227 28, T0227-impl 7 | 35 | 35 | +0 | T0227_1_MacroDeclarations.swift 12, T0227_2_MacroNamesInModeC.swift 16, T0227_3_ImplementationChoices.swift 7 |
| W00 | W00 1 | 1 | 1 | +0 | ScaffoldTests.swift `versionIsSet()` 1 |
| W02 | W02 111, W02-followups 33 | 144 | 144 | +0 | W02_0_LexiconLoading.swift 25, W02_11_OtherInvisibleCharacters.swift 9, W02_12_LatinInProjectDictionary.swift 9, W02_13_GershayimInLowercaseWord.swift 7, W02_14_ScalarExactLookup.swift 8, W02_1_Normalizer.swift 13, W02_2_FormatCharacters.swift 7, W02_3_FinalForms.swift 5, W02_4_CasingRoundTrip.swift 12, W02_5_SpellingVariants.swift 6, W02_6_StrictMaps.swift 14, W02_7_TierPrecedence.swift 14, W02_8_LexiconCheck.swift 15 |
| W03 | W03 81 | 81 | 81 | +0 | W03_0_Lexer.swift 12, W03_1_KeywordTable.swift 25, W03_2_Markers.swift 13, W03_3_Slashes.swift 12, W03_4_Strings.swift 7, W03_5_Corpus.swift 4, W03_6_ContextualKeywords.swift 8 |
| W04 | W04 12, W04-0016-base-names 11, W04-0113-base-name-folding 2, W04-followups 12, W04-main 37, W04-modifier-details 19 | 93 | 93 | +0 | W04_0_DollarInIdentifierTests.swift 12, W04_10_BaseNames.swift 11, W04_10b_BaseNameFolding.swift 2, W04_1_Golden.swift 9, W04_2_Fallbacks.swift 13, W04_3_SourceMap.swift 10, W04_5_Diagnostics.swift 5, W04_7_RewriterKeywordUses.swift 12, W04_9_ModifierDetails.swift 19 |
| W05 | W05 46, W05-hash-keywords 18, W05-keyword-variants 17 | 81 | 81 | +0 | W05_10_HashKeywordVariants.swift 14, W05_10_VerifyByteComparison.swift 4, W05_1_Idempotence.swift 3, W05_2_Markers.swift 10, W05_3_RoundTrip.swift 7, W05_4_Verify.swift 10, W05_5_Gershayim.swift 3, W05_6_BuildForm.swift 6, W05_8_SpellingTable.swift 7, W05_9_KeywordVariants.swift 10, W05_9_KeywordVariantsFmt.swift 7 |
| W06 | W06 27, W06-0091-small-points 8, W06-compounds-and-lexicon-merges 17, W06-keyword-variants-and-operators 29 | 81 | 81 | +0 | W06_0_Parts.swift 8, W06_10_LexiconMerges.swift 3, W06_10_LexiconMergesCheck.swift 5, W06_11_SmallPoints.swift 8, W06_1_Golden.swift 8, W06_2_RoundTrip.swift 2, W06_3_Index.swift 1, W06_4_BestEffort.swift 4, W06_5_Missing.swift 4, W06_7_KeywordVariants.swift 18, W06_7_KeywordVariantsResults.swift 5, W06_8_Operators.swift 6, W06_9_Compounds.swift 9 |
| W07 | W07 67, W07-0106-latin-letters 3, W07-0106-review-points 7, W07-0110-families 21, W07-review 24, W07-review-2 8 | 130 | 130 | +0 | W07_0_Loaders.swift 10, W07_10_Autoclosure.swift 2, W07_10_ConstantRange.swift 2, W07_10_FormArguments.swift 3, W07_10_LatinLetters.swift 3, W07_11_Families.swift 21, W07_1_Forms.swift 5, W07_1_Generate.swift 5, W07_1_Reader.swift 4, W07_2_ModuleNames.swift 3, W07_3_Derivation.swift 9, W07_4_Senses.swift 6, W07_4_Words.swift 6, W07_5_Coverage.swift 7, W07_6_BToC.swift 4, W07_6_MacrosAndSelectors.swift 8, W07_7_SDKDiff.swift 4, W07_8_Disfavored.swift 4, W07_8_Mutability.swift 2, W07_8_Ownership.swift 6, W07_8_ProtocolAliases.swift 3, W07_8_StaticReceivers.swift 5, W07_9_LanguageMode.swift 2, W07_9_LanguageModeAPI.swift 2, W07_9_Mirror.swift 4 |
| W08 | W08 95, W08-0116-review-follow-ups 32 | 127 | 127 | +0 | W08R_1_AuditInitializers.swift 3, W08R_2_AuditNoModeC.swift 4, W08R_3_AddKeywordWords.swift 3, W08R_4_GenericSpecialization.swift 7, W08R_5_ArgumentLabels.swift 4, W08R_6_Resolution.swift 10, W08R_7_ScanInterpolation.swift 1, W08_1_Formats.swift 13, W08_1_IndexDump.swift 11, W08_1_Resolve.swift 9, W08_1_Senses.swift 4, W08_1_SymbolTable.swift 6, W08_1_Syntactic.swift 12, W08_2_Add.swift 6, W08_2_Append.swift 7, W08_2_CommonWords.swift 4, W08_2_Scan.swift 8, W08_2_Suggest.swift 8, W08_3_Audit.swift 7 |
| W09 | W09-btoc 61, W09-btoc-fallback-report 9, W09-btoc-manifest-parents 5, W09-btoc-target-facts 7 | 82 | 82 | +0 | W09_1_ManifestParents.swift 5, W09_1_RequirementContexts.swift 20, W09_1_TargetFacts.swift 7, W09_2_ImplicitNames.swift 17, W09_3_BuiltinLabel.swift 7, W09_4_Attributes.swift 10, W09_5_TupleLabels.swift 7, W09_6_FallbackReport.swift 9 |
| T0187 | counted in T0186-spelling | - | 5 | 0 | T0187_LexiconSpelling.swift 5 |
| T0189 | (none) | 0 | 39 | +39 | T0189_1_FinalForms.swift 11, T0189_2_CompoundEntries.swift 10, T0189_3_StringEscape.swift 7, T0189_4_ReservedKeywordWords.swift 4, T0189_5_InvisibleCharacters.swift 7 |
| T0194 | counted in T0193-fixes | - | 6 | 0 | T0194_1_TupleLabelsAcrossFiles.swift 6 |
| T0197 | counted in T0193-fixes | - | 14 | 0 | T0197_1_KeywordLabelsInCompoundNames.swift 10, T0197_2_KeywordLabelRules.swift 4 |
| T0204 | (none) | 0 | 13 | +13 | T0204_1_LabelsOfUnwrappedMembers.swift 8, T0204_2_MemberwiseCompoundNames.swift 5 |
| T0205 | (none) | 0 | 14 | +14 | T0205_1_SurvivingMutants.swift 14 |
| T0206 | (none) | 0 | 38 | +38 | T0206_1_CompoundNameCollisions.swift 8, T0206_2_BuildFormFinalLetters.swift 12, T0206_3_FmtNeverJoinsNames.swift 6, T0206_4_InvisibleCharacterLines.swift 7, T0206_5_FinalFormMarks.swift 5 |
| T0210 | (none) | 0 | 31 | +31 | T0210_1_BuildAgreesWithFmt.swift 6, T0210_2_CollisionLines.swift 6, T0210_3_FmtOneCallOneProgram.swift 5, T0210_4_ProjectDictionaryCollisions.swift 4, T0210_5_JoinRule.swift 8, T0210_6_FormatterMarks.swift 2 |
| T0211 | (none) | 0 | 17 | +17 | T0211_1_Rulings.swift 9, T0211_2_StandBackConditions.swift 8 |
| T0213 | (none) | 0 | 13 | +13 | T0213_1_SwiftSourcesOfTheTarget.swift 7, T0213_2_FactsFilePath.swift 6 |
| T0222 | (none) | 0 | 9 | +9 | T0222_1_HarnessLibrary.swift 9 |
| **total** | | **1333** | **1507** | **+174** | |
