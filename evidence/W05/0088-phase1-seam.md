# Tasks 0088/0086: phase 1 (the verify seam only)

Workspace: /Users/yankee/Documents/Projects/gikh/.worktrees/t0085. The only file changed is Sources/GikhCore/Verify.swift. This is a pure refactor and nothing about `#` was touched. I ran no jj or git command that writes.

## Code added (exact diff)
```diff
diff --git a/Sources/GikhCore/Verify.swift b/Sources/GikhCore/Verify.swift
index c692812..38dd169 100644
--- a/Sources/GikhCore/Verify.swift
+++ b/Sources/GikhCore/Verify.swift
@@ -117,6 +117,19 @@ public struct Verifier: Sendable {
     /// ``VerifyProblem/Kind``'s cases (docs/fmt-and-verify.md §6.1). Empty for fmt output.
     /// `gikhPath` is passed to B→C as is.
     public func verify(_ text: String, gikhPath: String) -> [VerifyProblem] {
+        verify(text, gikhPath: gikhPath) { (modeC, keywords) throws(CToBError) -> String in
+            try CToB.transpile(modeC.text, sourceMap: modeC.sourceMap, keywords: keywords)
+        }
+    }
+
+    /// ``verify(_:gikhPath:)`` with the C→B step of the round trip (§6.1 item 5) given by the
+    /// caller: `restore` gets B→C's output and the keyword table and returns the Mode B text to
+    /// compare byte for byte. A test seam (task 0086); the command line uses
+    /// ``verify(_:gikhPath:)``, which passes `CToB.transpile`.
+    public func verify(
+        _ text: String, gikhPath: String,
+        restoring restore: (ModeCFile, KeywordTable) throws(CToBError) -> String
+    ) -> [VerifyProblem] {
         // 1. Lex, removing markers inside tokens.
         let repaired: RepairedLexing
         do {
@@ -153,7 +166,7 @@ public struct Verifier: Sendable {
         problems += markerProblems(repaired, formatted: ModeBFormatter.annotate(spelled.bareTokens))
 
         // 5. B→C→B, only for a file that is otherwise in fmt form.
-        if problems.isEmpty, let problem = roundTripProblem(text, gikhPath: gikhPath) {
+        if problems.isEmpty, let problem = roundTripProblem(text, gikhPath: gikhPath, restore: restore) {
             problems.append(problem)
         }
 
@@ -213,7 +226,10 @@ public struct Verifier: Sendable {
 
     // MARK: B→C→B (§6.1 item 5)
 
-    private func roundTripProblem(_ text: String, gikhPath: String) -> VerifyProblem? {
+    private func roundTripProblem(
+        _ text: String, gikhPath: String,
+        restore: (ModeCFile, KeywordTable) throws(CToBError) -> String
+    ) -> VerifyProblem? {
         let start = TextPosition(offset: 0, utf8Offset: 0, line: 1, column: 1)
         let modeC: ModeCFile
         do {
@@ -229,7 +245,7 @@ public struct Verifier: Sendable {
         }
         let back: String
         do {
-            back = try CToB.transpile(modeC.text, sourceMap: modeC.sourceMap, keywords: keywords)
+            back = try restore(modeC, keywords)
         } catch {
             var position = start
             if case .sourceMapMismatch(let entry) = error {
```

Deviation from the report's text: the new public method is declared in the body of `public struct Verifier` (Verify.swift:129-132), not in an `extension Verifier`. The signature and the call site are identical: `public func verify(_ text: String, gikhPath: String, restoring restore: (ModeCFile, KeywordTable) throws(CToBError) -> String) -> [VerifyProblem]`. The typed-throws closure type compiles as written. `verify(_:gikhPath:)` (Verify.swift:119) now calls the new method with `CToB.transpile(modeC.text, sourceMap: modeC.sourceMap, keywords: keywords)`. The private `roundTripProblem` takes `restore` and calls it where it previously called `CToB.transpile`. Everything else is unchanged.

## Build
```
$ NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors   # without the held file
Build complete! (8.76 sec)   # no warnings or errors
$ (held file copied to Tests/GikhCoreTests/W05_10_VerifyByteComparison.swift, unchanged) same command
Build complete! (5.55 sec)   # no warnings or errors
```

## swift test with the held file in place (NO_COLOR=1 swift test -Xswiftc -warnings-as-errors, exit 1)
```
✘ Test run with 443 tests in 47 suites failed after 2.845 seconds with 13 issues.
✘ Test aNameThatWouldBecomeAHashKeywordIsLeftAsWrittenAndTheRestIsFormatted() failed
✘ Test eachSuchNameIsListedWithTheHashKeyword() failed
✘ Test fmtNeverProducesAHashKeywordTextTheInputLacked() failed
✘ Test fmtOutputIsAFixedPointWithTheSameListing() failed
✘ Test onlyTheOrdinaryRewritesAreChanges() failed
✘ Test verifyOnTheFormattedFileReportsWhatFmtWarnedAbout() failed
✘ Test verifyReportsEachSuchNameWithTheKeywordVariantMessage() failed
✔ Suite W05_10_VerifyByteComparison passed after 2.792 seconds.
✘ Suite W05_10_HashKeywordVariants failed after 2.793 seconds with 13 issues.
```
443 tests ran. Exactly 7 failed, all in W05_10_HashKeywordVariants, and they are the 7 the tests report names as failing on the `#` defect (13 issues among them). The 4 held tests in W05_10_VerifyByteComparison all PASS. Every other test passes: 436 "passed" lines.

## After removing the copy
```
$ rm Tests/GikhCoreTests/W05_10_VerifyByteComparison.swift
$ shasum -a 256 -c evidence/W05/0088-tests-before-lock.sha256
Tests/GikhCoreTests/W05_10_HashKeywordVariants.swift: OK
scripts/checks/W05.10.sh: OK
Tests/Fixtures/W05/hash-keywords/code.gikh: OK
Tests/Fixtures/W05/hash-keywords/code.expected: OK
Tests/Fixtures/W05/hash-keywords/edge.gikh: OK
Tests/Fixtures/W05/hash-keywords/edge.expected: OK
Tests/Fixtures/W05/hash-keywords/verify-clean.gikh: OK
Tests/Fixtures/W05/hash-keywords/held/W05_10_VerifyByteComparison.swift.txt: OK
$ find Tests scripts Spikes \( -name .build -o -name .swiftpm \) -type d   # (empty)
$ git status --porcelain
 M Sources/GikhCore/Verify.swift
 A Tests/Fixtures/W05/hash-keywords/code.expected
 A Tests/Fixtures/W05/hash-keywords/code.gikh
 A Tests/Fixtures/W05/hash-keywords/edge.expected
 A Tests/Fixtures/W05/hash-keywords/edge.gikh
 A Tests/Fixtures/W05/hash-keywords/held/W05_10_VerifyByteComparison.swift.txt
 A Tests/Fixtures/W05/hash-keywords/verify-clean.gikh
 A Tests/GikhCoreTests/W05_10_HashKeywordVariants.swift
 A evidence/W05/0088-tests-before-lock.sha256
 A evidence/W05/0088-tests-report.md
 A scripts/checks/W05.10.sh
```
Note: one `git status` run right after the `rm` briefly listed the copy as deleted (D). The next run no longer did. `git diff --cached` was empty, and `jj --ignore-working-copy diff -r @` never contained the copy. My reading is that the index (jj's intent-to-add bookkeeping) was refreshed while the copy existed. Nothing of it is recorded now.

VERDICT: PHASE 1 DONE
