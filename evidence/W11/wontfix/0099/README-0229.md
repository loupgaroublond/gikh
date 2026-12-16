# 0099: behaviour proof (task 0229); `README.md` is task 0228's

`repro-behaviour.swift` (the `@objc` forwarder that task 0228 found to compile) prints `DIFFERENT:` lines, `behaviour.txt` holds
the runs at `-Onone` and `-O`: the Yiddish selector is `ענדיקן:`, Apple's is `terminate:`; a menu item built with the Yiddish
selector is not found by a lookup of its action by Apple's name (`NSSelectorFromString("terminate:")`). Both classes still
respond to both selectors, because the forwarder calls the original, so a call through the action works; what is lost is the
identity of the action.

Alternatives (`attempts.txt` of 0228: `@objc(terminate:)` conflicts with the original's selector; `attempts-0229.txt`):
`alt-static-selector.swift` COMPILES and the selector is EQUAL to Apple's: a generated static `Selector` constant with
B→C rewriting `#selector(…)` into a reference to it. It is a new library declaration per method (not a rename) and a rewrite of
the construct. See `0229-report.md`, finding F1.
