# Task 0213: mutation run of the green facts-file suite

Suite `T0213_2_FactsFilePath` (6 tests), active copy, `swift test --filter T0213_2`, foreground,
time limit 580 s. Each mutation applied by script to the tool of `prwqvrnz`, run, `jj restore
Sources`; `jj diff --stat Sources` was empty after each. Unmutated: all pass (red-run log).

| Mutant (as the review) | Edit | Result | Killed by |
|---|---|---|---|
| M10: `unknown-import` not written | `ModeCTargetFacts.swift` `for module in unknownImports` -> `in [String]()` | **killed**, 12 issues | `theFactsFileHasTheUnknownImport` (4), `throughTheFactsFileTheLabelIsLeft` (4) |
| M11: parsed into another kind | `default: facts.unknownImports.append` -> `facts.extensionProperties.append` | **killed**, 8 issues | `throughTheFactsFileTheLabelIsLeft` (4 programs) |
| M16: import in `#if` ignored | prepass `visit(ImportDeclSyntax)` skips an import with an `IfConfigClauseSyntax` ancestor | **killed**, 9 issues | `theFactsFileHasTheUnknownImport`, `throughTheFactsFileTheLabelIsLeft` (the three `#if` shapes) |
| M8: `transpile-for-build` without facts counts as having them | `BuildCommands.swift` `hasTargetFacts: factsFile != nil` -> `true` | **killed**, 5 issues | `withoutFactsAnOwnMemberIsNeverReplaced` (2), `withoutFactsNothingIsRestored` |

All four killed, none survived.
