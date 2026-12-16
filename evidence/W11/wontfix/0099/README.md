# 0099: `#selector` of Apple's methods. LEFT OPEN: an attempt compiles, with another meaning

`repro.swift`: "argument of '#selector' refers to instance method 'ענדיקן' that is not exposed to Objective-C".
`attempts.txt`: adding `@objc` to the forwarding method **compiles** (attempt 1), but `run.txt` shows the selector is
`ענדיקן:`, not `terminate:`: code that looks the action up by name (menu items, the responder chain, `responds(to:)`,
KVC) does not see the Apple method; `@objc(terminate:)` conflicts with the original ("conflicts with method 'terminate'
with the same Objective-C selector"). This is a behaviour question (task 0229's kind), not a compiler error.
