# W07 amendment 1, question 1: the `pile/` derived-entry lines

**The rule** (BG §9.4, last paragraph, and `BibliotekDictionary.derive`'s doc comment): each
derived entry's location is the line of **its own declaration**, meaning the first token of the
member (its first attribute, if it has one). The line of the enclosing `extension` is not used.
The Kit test follows this rule: `count(of:)` is at 24, its `@discardableResult` line, and
`extension Kit::Box {` is on line 23.

**My scratch output** (`/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w07/pile/gen/wrapper.swift`,
which is byte-identical to TP §1.12):

- line 11: `extension Pile::Queue {`
- line 12: `    @_transparent public func שפיץ() -> Swift::Int? {`, the `Pile.Queue top()` entry
- line 17: `extension Pile::Stack {`
- line 18: `    @_transparent public func שפיץ() -> Swift::Int? {`, the `Pile.Stack top()` entry

So the correct lines are 12 and 18. When I wrote the plan I put down the extension lines by
mistake.

**Corrected sentence for TP §3.1** (the end of the `pile/` paragraph):

> `BibliotekFormCheck` finds no violation in either expected file, and
> `BibliotekDictionary.derive` of them gives the manifest's 5 dictionary entries
> (`#module Pile ↔ ״הויפן` at line 4, then lines 7, 9, 12, 18).

ANSWER: 12 and 18 (the plan's 11 and 17 are wrong)
