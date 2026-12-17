# Task 0183: independent review of the implementation (the English-labelled twin, D-0139; D-0188)

Reviewer: rev-0183 (claude-opus-5-5), one round (D-0164). I wrote none of this change.
Reviewed chain: `pslsztnl … pxrrppqp` on `attempt-003`; review commits on top (`jj new pxrrppqp`).
Workspace: `.worktrees/t0183b`. Scratch outside the repository.

## Read

`evidence/W09/0183-impl-report.md`, `0183-count-gap.md`, `0183-tests-forward-report.md`, `tasks/0183-*.md`,
DECISIONS D-0139, D-0164, D-0179 item 6, D-0180, D-0183, D-0184, D-0188; the diff
`jj diff --from attempt-003 --to pxrrppqp Sources docs Tests` (CToB +8, ModeCFallbackContexts +188/−,
ModeCModels +18, ModeCWriter +79, T0183_6 +54, docs/b-to-c.md §4.7).

First reading of the code (to be checked by runs below):

- Twin planning (`FallbackContextRules.twins`): every `init` with a body directly in an extension (also inside `#if`
  clauses) with at least one first name that is a Yiddish label of any variadic `init` entry (first entry wins;
  not equal to its English). What is extended is not looked at, as D-0139 point 1 says.
- Twin text (`ModeCWriter.twinText`): the Mode C signature from the declaration's first token to the body's `{`,
  whitespace and comments folded to one space, entry labels replaced by English, `_` names generated
  (`gikh_p<n>`), `inout` → `&`, `@autoclosure` → `x()`, packs → `repeat each`; body `{ [try] [await] self.init(…) }`.
  An own variadic parameter gives `#error("gikh: …")`.
- Rule B: `T.self` and `(T)` recognised recursively in `libraryType`; the implicit `.init` refusal and its label removed.
- C→B: an inserted `fallback` entry with empty Mode B text, spanning more than its first token, preceded by `; `,
  is removed with the `; `.
- Model rule: no alias when the class name equals its ASCII name; no rename/forwarder for such a property.

## Runs and findings

(Extended below as the runs come in.)
