# Review 24: lock change D-0112, `scripts/checks/W07.8.sh` (check W07.8, the mirror scanner)

Reviewer: reviewer-d0104 (independent; did not write the change). Date: 2026-12-01.

- Current file (head `d5c78a8`): SHA-256 `754980ce0a8ecab5847193fb830804c411ff44c8e545ef42093c9d71e6aa19f1`.
- Proposed file: `…/tmp/lockchange-d0112/scripts/checks/W07.8.sh`, SHA-256
  `8a21e7424faf5333dcbc2b623ab5d2ea3aaca1885fa344b65d6d3389fb887ea7`.
- `diff`: in `reachable_params`, line 486, `strip_attrs(p).split()[0] == e` becomes
  `strip_attrs(p).split()[0].rstrip(":") == e`; the docstring gains a clause. Nothing else.
- Method: read the function, both of its callers, the six wrappers, D-0061 item 2, and the
  orchestrator's log of a full run. I ran nothing myself: the pass of the proposed script is taken
  from `verify-w078-proposed.log`, the failure of the current one from the implementer's report §5.1.

## 1. Is the claim true? Yes.

- The six wrappers are `Sources/ביבליאָטעק/״אַרגומענט־צעגלידערער/״אַרגומענט־צעגלידערער.swift` lines 56,
  62, 68, 106, 112, 118. Each is `@_disfavoredOverload @_transparent public init(wrappedValue: T, …)`;
  every other parameter has a Yiddish label and a default (read by program: 2, 1, 2, 4, 4, 4 such
  parameters, none without a default).
- D-0061 item 2(b): a wrapper is disfavored when an English call can reach it, that is, it has the
  original's base name and needs no Yiddish label. `Flag(wrappedValue: x)`, which is what
  `@Flag var x = false` writes, fits the wrapper and the original alike, so the attribute is right
  on all six.
- The old line took the first word of `wrappedValue: Value`, which is `wrappedValue:` with its
  colon, compared it with the English label `wrappedValue` from the forwarding call, found them
  different, and so asked that parameter for a default. It has none, the wrapper was judged not
  reachable, and the attribute "without reason". That is the check misreading valid Swift, not the
  library being wrong.
- The single name is required: locked test `T0139_1 theParameterIsWrittenOnceWhenItsInternalNameIsTheLabel`
  exists, and the library has no doubled name anywhere.
- With the proposed line the full run reports 0 in every offender class and
  `173 carry @_disfavoredOverload; 97 reachable …; 76 wrap a disfavored original`: 97 + 76 = 173, so
  the rule still holds as "exactly (a) or (b), never both".

## 2. Does stripping the colon let anything through? No.

- A Swift label is an identifier and cannot end in a colon. After the first word of a parameter
  text, a trailing colon can only be the separator of a one-name parameter, so removing it yields
  the label and nothing else. No false equality can arise: the comparison is still exact.
- `_ x: T`: the first word is `_`; unchanged.
- `label:Type` without a space: the first word is `label:Type` before and after; it stays "differs",
  as today. The generator always writes the space, and the interfaces do too.
- In the whole generated library the only one-name parameters are these six `wrappedValue:`
  (counted by program), so the change alters the verdict on exactly these six wrapper lines.
- The same function also judges the originals in the interfaces (line 527), with `wrappedValue`
  passed as the English label on purpose (the comment there: "`wrappedValue` stays English in the
  wrapper"). Interfaces always write `wrappedValue: T` with one name, so the old line never matched
  there either. With the fix an original whose only undefaulted labelled parameter is
  `wrappedValue` counts as reachable, which is what that comment intends. This feeds the manifest
  step's two tests; one of them ("wrapped although every original read is disfavored and
  reachable") becomes able to fire in a case it could not before, so that side gets stricter. The
  full run shows 0 for both.

## 3. Is the same first-word reading used elsewhere?

One more place, line 208 in step 3 (the sweep): `label = p2.split()[0]`. There the label is only
compared with `_`, and `wrappedValue:` and `wrappedValue` both differ from `_`, so it needs no
change. The interface reader's own names (line 521) split on the colon first and are already
right. No other occurrence.

Not part of this change and no reason to hold it: a label written in backticks would not equal its
bare English form in this comparison; the library has none.

## 4. `bash -n`

Passes on the proposed file.

VERDICT: APPLY
