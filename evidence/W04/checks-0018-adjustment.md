# W04 task 0018 adjustment

Both scripts pass bash -n. W04.4 re-run from the workspace fails only on its precondition: 'Tests/Fixtures/W04/builds/hello-package/Package.swift does not exist'. The new grep filter was tested on sample lines: the .gikh 'no rule' line is allowed, any other warning is flagged. W04.4b not run.

## W04.4.sh diff
```diff
22,23c22,24
< # Task 0018: a plugin build's full output has no 'warning:' line at all.
< if grep -n 'warning:' "$WORK/build.log" > "$WORK/warn.txt"; then
---
> # Task 0018 / D-0031: SwiftPM's "no rule to process file '....gikh'" warning cannot be removed with
> # this toolchain, so it is the only warning allowed; any other 'warning:' line fails the check.
> if grep 'warning:' "$WORK/build.log" | grep -v -E "warning: no rule to process file '.*\.gikh'" > "$WORK/warn.txt"; then
25c26
<     fail "the swift build output of hello-package contains a 'warning:' line (task 0018): $(head -n 1 "$WORK/warn.txt")"
---
>     fail "the swift build output of hello-package contains a 'warning:' line other than the .gikh 'no rule to process file' one (task 0018, D-0031): $(head -n 1 "$WORK/warn.txt")"
84c85
< echo "the Mode B hello printed exactly expected-output.txt through swift build (no warnings) and gikh compile; nothing left behind"
---
> echo "the Mode B hello printed exactly expected-output.txt through swift build (no new warnings) and gikh compile; nothing left behind"
```

## W04.4b.sh diff (comment only)
```diff
31c31,33
< # Task 0018: no 'warning:' line, except Xcode's own appintentsmetadataprocessor line.
---
> # Task 0018 / D-0031: the fixtures' project.yml exclude *.gikh (EXCLUDED_SOURCE_FILE_NAMES), so no
> # 'no rule to process file' warning appears; the only 'warning:' line allowed is Xcode's own
> # appintentsmetadataprocessor 'Metadata extraction skipped' line.
```

VERDICT: ADJUSTED
