# Proposed lock change for task 0154: the W08.1 goldens of the cli

**Status: proposed, not applied.** Lane t0154 stopped here, as the brief requires when a locked file must change.

## Why a locked file must change

Task 0154 was decided as "reword the original's help text in `.mode-a/cli` so that neither build
wraps there; do not weaken `transcript_names.py`". Any edit to `.mode-a/cli/Sources/*.swift`
changes `Tests/Fixtures/W08/apps/cli/sources.sha256`, which W08.1 compares byte for byte ("Mode A
sources of cli changed since the goldens were made: regenerate them (scripts/w08-goldens.sh) in a
reviewed lock change"). The other way (joining wrapped help lines in `transcript_names.py`) is a
lock change too, and the one the decision rejected. So there is no route to W09a.8 without a lock
change.

## The edit of the original (not applied to `.mode-a/cli`)

`mode-a-Commands.swift.diff`, one line, line count unchanged (so CHECKLIST.md's line citations hold):

```
-    @Argument(help: "דער סטיל צו פֿאַרוואַנדלען אין: \(CaseStyle.allCases.map(\.rawValue).joined(separator: ", ")).")
+    @Argument(help: "אין װעלכן סטיל צו שרײַבן די בוכשטאַבן פֿונעם טעקסט.")
```

("In which style to write the letters of the text.") Why this shape:

- The cause is the interpolated value list: ArgumentParser wraps the help at column 80 (54
  characters after the 26-column label), and the derived value names before the break have
  other lengths in the two builds. ArgumentParser already prints `(values: …)` after the help,
  so the list in the prose was a duplicate; dropping it removes every derived name from the prose.
- The prose is 48 grapheme clusters, chosen inside the window 45…53 in which ArgumentParser's
  greedy wrap (`String.wrapped(to:wrappingIndent:)`, `prefix(54)`, break at the last space) always
  breaks exactly before `(values:`: line 1 is the fixed prose in both builds, line 2 is
  `(values: …)` alone (39 characters in both builds today; 15 to spare before value names that
  grow under a rename could wrap it). The prose cannot move under a rename: it holds no name.
- Every other help line of the transcript was measured (`margins.py` in the lane's scratch): the
  other wrapped lines are pure prose in a fixed column; every label is either below 24 characters
  in both builds or above it in both (`--excerpt-length <excerpt-length>` 33, `--אױסצוג־לענג
  <אױסצוג־לענג>` 27), so no line moves between "same line" and "own line".
- Spelling: YIVO, in the repository's `fmt` form (װ U+05F0; ײַ as ײ plus pasekh), as D-0141.

## What the edit costs (for the reviewer)

The cli stops using three standard-library symbols that only this line used:
`CaseIterable.allCases`, `RawRepresentable.rawValue` (and its key path `\.rawValue`), and
`BidirectionalCollection.joined(separator:)`; `Collection.map(_:)` goes from 3 uses to 2. The scan
of the cli goes from 148 symbols to 145. The key-path fallback count of the cli in PROGRESS.md
goes from 2/2 to 1/1 (W09a.10 reads it; updated in the companion change).
`Examples/cli/SYMBOLS.md` still lists `allCases`, `rawValue` and `\.rawValue`; it is not checked
against use (W07.5 reads only its type names), and is left unchanged here: a decision for the
reviewer whether to trim it.

If losing those symbols is not acceptable, the alternative that keeps them is to move the list
out of the wrapped help into ArgumentHelp's `discussion:` (printed on its own lines, short enough
never to wrap); it also needs this same lock change (new hash, and the scan gains `ArgumentHelp`'s
initializer), and it keeps the duplicate of `(values: …)`. Not tried.

## The locked files that change

`Tests/Fixtures/W08/apps/cli/{sources.sha256, scan.table.txt, scan.yaml, scan.diff}`: the new
versions are under `Tests/Fixtures/W08/apps/cli/` here, the unified diff in `fixtures.diff`.
They were produced by replicating W08.1's steps 2, 3 and 5 on the edited Mode A with the
**pinned** inputs of `Tests/Fixtures/W08/apps/cli/` (config, manifest, macros, selection,
lexicon), not with `scripts/w08-goldens.sh`, which would also copy the current
`bibliotek/`/`lexicon/` files into the fixture. xcodebuild of the edited Mode A:
`w08-trial-xcodebuild.log` (BUILD SUCCEEDED). The only differences are the hash of
`Commands.swift` and the four symbol rows above; nothing else in the other apps' goldens changes.
Applying it with `scripts/w08-goldens.sh --replace` is equally possible but brings in any drift of
the pinned inputs; the reviewer chooses.

## To apply (after review)

1. Apply the one-line edit to `.mode-a/cli/Sources/Commands.swift` (the lane's backup of the
   untouched directory is in its scratch `backup-mode-a-cli/`).
2. Copy the four files into `Tests/Fixtures/W08/apps/cli/`, relock (`scripts/testlock.py`), with a
   D-entry recording the reason above.
3. Land the companion change of lane t0154 (Examples/cli Commands.gikh, mode-a.sha256,
   mode-a/expected-transcript.txt, expected-transcript.txt, evidence/W09/cli, PROGRESS.md
   fallback count), which was made from exactly this edit; it must not land without steps 1 and 2.
4. Run W08.1 and W09a.1 … W09a.12.
