# Task 0085 — phase 1 report (declarations only)

Workspace: /Users/yankee/Documents/Projects/gikh/.worktrees/t0085. Changed files: Sources/GikhCore/ModeBFormatter.swift, Sources/GikhCore/Verify.swift (nothing else; no jj/git writes).

## Declarations added (exact diff)
```diff
diff --git a/Sources/GikhCore/ModeBFormatter.swift b/Sources/GikhCore/ModeBFormatter.swift
index 5374762..2ed1e9f 100644
--- a/Sources/GikhCore/ModeBFormatter.swift
+++ b/Sources/GikhCore/ModeBFormatter.swift
@@ -24,16 +24,43 @@ public struct FormatChange: Hashable, Sendable {
     }
 }
 
+/// A recorded variant of a keyword's Yiddish word, found in a code word outside backticks
+/// (task 0085, D-0045): fmt does not rewrite it, it warns.
+public struct KeywordVariant: Hashable, Sendable {
+    /// The variant as written (stored form).
+    public var variant: String
+    /// The keyword's Yiddish word (``KeywordRow/yiddish``).
+    public var official: String
+    /// The keyword's English word, e.g. `init`.
+    public var keyword: String
+    /// The position of the variant's first scalar, in the input text.
+    public var position: TextPosition
+    /// The warning text.
+    public var message: String
+
+    public init(variant: String, official: String, keyword: String, position: TextPosition, message: String) {
+        self.variant = variant
+        self.official = official
+        self.keyword = keyword
+        self.position = position
+        self.message = message
+    }
+}
+
 /// The result of ``ModeBFormatter/format(_:spellings:)``.
 public struct FormattedModeB: Sendable {
     /// The text in fmt form (or build form, with ``SpellingTable/none``).
     public let text: String
     /// Every spelling change, in input order.
     public let changes: [FormatChange]
+    /// Every keyword variant left as written, in input order (only from
+    /// ``ModeBFormatter/format(_:spellings:keywords:)``).
+    public let keywordVariants: [KeywordVariant]
 
-    public init(text: String, changes: [FormatChange]) {
+    public init(text: String, changes: [FormatChange], keywordVariants: [KeywordVariant] = []) {
         self.text = text
         self.changes = changes
+        self.keywordVariants = keywordVariants
     }
 }
 
@@ -57,6 +84,14 @@ public enum ModeBFormatter {
         return FormattedModeB(text: annotate(spelled.bareTokens), changes: spelled.changes)
     }
 
+    /// `gikh fmt` knowing the keywords (task 0085, D-0045): a variant of a keyword's Yiddish word
+    /// is not rewritten but listed in ``FormattedModeB/keywordVariants``.
+    public static func format(
+        _ text: String, spellings: SpellingTable, keywords: KeywordTable
+    ) throws(ModeBError) -> FormattedModeB {
+        fatalError("unimplemented: task 0085")
+    }
+
     // MARK: The lexer of fmt (§2.9)
 
     /// The keyword table fmt lexes with: empty, so markers and spellings never depend on which
diff --git a/Sources/GikhCore/Verify.swift b/Sources/GikhCore/Verify.swift
index 8d0b299..3b5f889 100644
--- a/Sources/GikhCore/Verify.swift
+++ b/Sources/GikhCore/Verify.swift
@@ -44,10 +44,14 @@ public struct VerifyProblem: Hashable, Sendable {
     public var kind: Kind
     /// Where in the file (``TextPosition/line`` and ``TextPosition/column`` are printed).
     public var position: TextPosition
+    /// The keyword's English word when the problem is a keyword variant (task 0085); `nil`
+    /// otherwise.
+    public var keyword: String?
 
-    public init(kind: Kind, position: TextPosition) {
+    public init(kind: Kind, position: TextPosition, keyword: String? = nil) {
         self.kind = kind
         self.position = position
+        self.keyword = keyword
     }
 
     /// The exact message of docs/fmt-and-verify.md §6.2 (printed after `<file>:<line>:<column>: `).
```

Notes:
- All declarations match the test report's "API assumed" section verbatim; nothing beyond it was needed.
- Existing signatures unchanged: `FormattedModeB.init(text:changes:)` and `VerifyProblem.init(kind:position:)` call sites compile unchanged via the defaulted last parameters. `VerifyProblem.message`, `Verifier.verify`, the old `format(_:spellings:)` and FormatCommands are untouched.
- Side note for phase 2: `VerifyProblem` is `Hashable` by synthesis, so `keyword` now takes part in `==`/hash. With every existing producer passing nil this changes nothing today.

## Scratch build with the held tests
Scratch copy: /Users/yankee/.claude/jobs/7b2fa5e1/tmp/t0085-phase1/ (Package.swift, Package.resolved, Sources, Plugins, Tests copied; held file copied to Tests/GikhCoreTests/W05_9_KeywordVariantsFmt.swift there only).
```
$ NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors
Build complete! (1,431.45 sec)   # exit 0, 0 warnings, 0 errors
```

## Workspace
```
$ NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors
Build complete! (997.38 sec)   # exit 0, 0 warnings, 0 errors

$ NO_COLOR=1 swift test -Xswiftc -warnings-as-errors   # exit 1
	 Executed 0 tests, with 0 failures (0 unexpected) in 0.000 (0.003) seconds
✘ Test run with 362 tests in 35 suites failed after 2.708 seconds with 3 issues.
✘ Test aBackticksWordIsNeverReported() failed
✘ Test aBackticksWordIsNeverReported() recorded an issue at W05_9_KeywordVariants.swift:149:9: Expectation failed: problems.filter { $0.position.line == 3 }.isEmpty
✘ Test aNonKeywordVariantKeepsItsOldMessageNextToKeywordVariants() failed
✘ Test aNonKeywordVariantKeepsItsOldMessageNextToKeywordVariants() recorded an issue at W05_9_KeywordVariants.swift:143:9: Expectation failed: problems.map { fpLine($0) } == expected
✘ Test verifyReportsEveryUnbacktickedKeywordVariantInFileOrder() failed
✘ Test verifyReportsEveryUnbacktickedKeywordVariantInFileOrder() recorded an issue at W05_9_KeywordVariants.swift:121:9: Expectation failed: problems.map { fpLine($0) } == expected
```
362 tests run (352 + 10 new); exactly the 3 expected bug-describing tests fail; nothing else fails. (XCTest line: 0 tests, the suite is swift-testing.)

Nothing left under Tests/, scripts/, Spikes/: `find Tests scripts Spikes -name .build -o -name .swiftpm` is empty; `git status --short` shows only the two Sources files.

## shasum -a 256 of the files that are not mine
```
356d84d3eefcc0bef7892077e99a261455933a18d954180d78850040f62c816d  Tests/GikhCoreTests/W05_9_KeywordVariants.swift
253fd72c3d96151d4f3518ef41076df8c68be58550dcc1909519dfb4af8a3ac6  scripts/checks/W05.9.sh
e915bde016a9174c923124722c5f64a53ed093b1cc0686b0ca62ce4dbe0f8808  Tests/Fixtures/W05/keyword-variants/held/W05_9_KeywordVariantsFmt.swift.txt
```

VERDICT: PHASE 1 DONE
