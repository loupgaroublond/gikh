# W01 acceptance checks: report

Created only: scripts/checks/W01.1.sh ... W01.8.sh and scripts/launch-app.sh. No jj/git state-changing commands. Every check honours GIKH_SPIKES_DIR (prints a NOTE when set; refuses to run if GIKH_SAVE_EVIDENCE is also set).

## Status
W01.1-W01.5 and W01.7 pass against the current real fixtures (W01.3 only structurally plus a copy: see below). W01.6 and W01.8 build and launch the real fixtures but stop at the screenshot step because the screen is locked.

## Blocker for W01.6 and W01.8
The screen is locked and the display asleep: CGSSessionScreenIsLocked=1, CGDisplayIsAsleep=1; plain `screencapture -x` yields an all-black image. Screen Recording permission is fine (CGPreflightScreenCaptureAccess() is true). A person must unlock the Mac and keep the display awake. Both checks then fail with:

  launch-app: screenshot failed: the screen is locked; unlock the Mac (and keep the display awake) so windows can be captured

If the cause were missing permission or the display being asleep, launch-app.sh names that cause in the same place. The screenshot success path, including the GIKH_SAVE_EVIDENCE=1 copy to evidence/W01/, could not be exercised. The real xcode-hello and xcode-yiddish fixtures do build and launch and stay up 10 s; both checks reach the screenshot step.

## Per check

### W01.1
- Asserts: `swift build -Xswiftc -warnings-as-errors` succeeds. `swift package describe` shows a library target exactly equal to U+05F4, פרוב, U+05BE, מאדול (code points verified), and exactly three targets. The library has a `public func`. The executable's sources contain the line `import ״פרוב־מאדול`.
- Prints (not asserted) the module name SwiftPM uses (c99name) and whether Package.swift has -module-alias / unsafeFlags. Current output: c99name = '_פרוב_מאדול' (with ״ and ־ mangled to `_`), -module-alias: yes, unsafeFlags: yes.
- Negative run: maqaf replaced by ASCII hyphen -> "swift build -Xswiftc -warnings-as-errors failed in Spikes/names" (a hyphenated name is not a valid module identifier).
- Not run: the describe-name comparison negatively (the hyphen case fails at the build step first).

### W01.2
- Asserts: after stripping comments, the ״יסוד code is exactly `@_exported import Foundation`. No פרוב source contains `import Foundation`. פרוב uses Date and imports ״יסוד. Package builds.
- Negatives run:
  - import Foundation added to main.swift -> "main.swift contains 'import Foundation'; the module must get Foundation only through ״יסוד"
  - extra declaration in ״יסוד -> "the ״יסוד target's code must be exactly '@_exported import Foundation', found: [...]"
  - Date removed -> "no source of the פרוב target uses Date"

### W01.3
- Asserts: `let דאטן = ״דאטן()` followed later, same indentation and scope, by `let ב = ״דאטן()`; both used afterwards; a type ״דאטן is declared; the executable's stdout is byte-equal to expected-output.txt.
- Negatives run:
  - `let ב` line changed -> "no פרוב source has the line 'let דאטן = ״דאטן()' followed later, in the same scope, by 'let ב = ״דאטן()'"
  - wrong expected output -> "the output of פרוב differs from Spikes/names/expected-output.txt"
  - missing expected file -> "Spikes/names/expected-output.txt is missing or empty"
- Not run on the real fixture: Spikes/names/expected-output.txt did not exist yet. The passing path was proven on a copy with a generated expected file.

### W01.4
- Asserts: exactly one .gikh and no .swift other than Package.swift, checked before and after the build. Starts from a deleted .build/. Snapshot (hashes of every file outside .build/ plus `git status --porcelain`) is identical before and after. A .swift file containing `#sourceLocation` and the .gikh's name exists under .build/. hello's stdout is byte-equal to expected-output.txt.
- Negatives run:
  - extra .swift -> "before the build: a .swift file other than Package.swift exists outside .build/"
  - second .gikh -> "before the build: Spikes/plugin-hello must hold exactly one .gikh file, found 2"
  - wrong expected output -> "the output of hello differs from Spikes/plugin-hello/expected-output.txt"
- Not run: a build that dirties the tree; a fixture with a hidden pre-generated source.

### W01.5
- Asserts: builds the root `gikh`, runs `gikh compile Spikes/compile-hello/hello.gikh -o <tmp>/hello`; nothing under compile-hello/ changes (hashes and listing); stdout byte-equal to expected-output.txt.
- Negative run: wrong expected output -> "the compiled program's output differs from Spikes/compile-hello/expected-output.txt".
- Not run: the leftover-files branch (cannot make gikh leave files).

### W01.6
- Asserts: Sources/ holds exactly one .gikh and no .swift. Clean build.sh run. Output must show `-warnings-as-errors`. Last line must be an absolute existing .app inside the fixture. launch-app.sh runs 10 s with a screenshot; the PNG is re-validated. With GIKH_SAVE_EVIDENCE=1 the screenshot is copied to evidence/W01/xcode-hello.png.
- Negatives run (fake fixture): a .swift in Sources -> "Spikes/xcode-hello/Sources must hold no .swift file"; no -warnings-as-errors in output -> "the build output never shows -warnings-as-errors being passed to the Swift compiler, so warnings were not errors"; the locked-screen path above.

### W01.7
- Asserts: for plugin-error and xcode-error, find the single line ending `// DELIBERATE-ERROR`, require it is not line 1, require the build to fail, and require `<file>.gikh:N:` followed by `error:` on one line, with ANSI colour stripped. Passes on both real fixtures.
- Negatives run:
  - marker moved to line 9 -> "swift build: the output has no 'error:' line naming main.gikh:9:"
  - error fixed so the build succeeds -> "swift build in Spikes/plugin-error succeeded; it must fail because of the deliberate error"
  - marker on line 1 -> "swift build: the deliberate error is on line 1; it must not be line 1"
  - fake xcode half: `:70:` when N is 7 -> rejected; exit 0 -> "Spikes/xcode-error/build.sh succeeded; it must fail because of the deliberate error"
- NO_COLOR is deliberately not set by the check (see below).

### W01.8
- Asserts: project.yml declares a target starting with U+05F4, containing U+05BE, otherwise Hebrew letters. Sources/ holds exactly one .gikh and no .swift. build.sh succeeds; last line is a .app whose NFC-normalised basename is `<name>.app`. Launches for 10 s with a screenshot; GIKH_SAVE_EVIDENCE=1 copies it to evidence/W01/xcode-yiddish.png.
- Negatives run (fake fixture): ASCII hyphen in the target name and missing leading ״ -> "no target name in project.yml starts with ״ (U+05F4), contains ־ (U+05BE) and is otherwise Hebrew letters; targets: ..."; wrong bundle name -> "the built bundle is named 'Other.app', expected '״בא־טעסט.app'".

## launch-app.sh design
- Reads CFBundleExecutable from Info.plist and launches with `open -n`. Finds the new process by exact executable path via libproc (proc_listpids / proc_pidpath, NFC-normalised comparison), so there is no name guessing and Hebrew names work (tested with an app named ״בא־טעסט).
- Fails if the process is gone after N seconds ("the app exited before Ns had passed"), tested.
- Screenshot: finds the app's largest layer-0 window with CGWindowListCopyWindowInfo and captures only that window with `screencapture -l`. Checks the image with CoreGraphics (at least 100x100, at least 8 distinct colours, so black frames are rejected); tested on the black full-screen capture and on a real image. On failure it diagnoses locked screen / asleep display / missing Screen Recording permission.
- Cleanup: TERM then KILL on every exit path (success, failure, INT, TERM, HUP); only touches pids it started. The wait is interruptible (`sleep & wait`); I fixed a bug where the trap only ran after the sleep. Tested TERM mid-wait: no process left.

## Toolchain notes (from the lead's follow-up)
- swift build emits ANSI colour escapes even when redirected (confirmed: 14 escape lines); NO_COLOR=1 removes them. W01.7 strips `\x1b\[[0-9;]*m` before matching, for both swift build and build.sh output.
- W01.7 does not set NO_COLOR: in one run with NO_COLOR=1 exported by the check, the match failed ("lines mentioning the file: none"), and I did not establish why (the fixture was also changing at that moment). A later run with NO_COLOR=1 in the environment passed, so I could not reproduce it. The check passes both ways.
- Module name: SwiftPM mangles ״ and ־ to `_` in c99name; import works via -module-alias. W01.1 prints this as evidence without failing.

## Ambiguities / things to watch
- build.sh is run from the repository root, so it must locate itself; the contract does not say.
- Warnings-as-errors in W01.6 is proven only by `-warnings-as-errors` appearing in build.sh's output (the compiler invocation); this fails if build.sh uses -quiet.
- W01.4 runs plain `swift build` (no warnings-as-errors), since the contract does not ask for it.
- Next step: with the Mac unlocked, run `GIKH_SAVE_EVIDENCE=1 GIKH_ROOT=$PWD bash scripts/checks/W01.6.sh` and `W01.8.sh`.
