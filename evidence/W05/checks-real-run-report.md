# W05 checks: real run against the implementation

Tree: `/Users/yankee/Documents/Projects/gikh/.worktrees/w05-impl` (`GIKH_ROOT`), `NO_COLOR=1`, foreground. Only W05.4.sh changed.

## W05.4 change
`ltr-runs.gikh` is left out of the pass step (comment in the script cites FV 5.4: #selector in Latin is a keyword of the real table, so verify must report it); the expected count is the number of files used (19, and at least 19 is required). New positive assertion: fmt then verify on `ltr-runs` must exit 1, print exactly one problem line `<file>:5:<col>: B→C→B changes "selector" to "<Yiddish word>"` (file, line 5, both words asserted; the column is not pinned because it depends on nothing the lexicon changes but is not stable data) and the summary `1 problems in 1 of 1 files`. Real output: `<file>:5:26: B→C→B changes "selector" to "סעלעקטאָר"`.

```diff
105a106,110
>     # fmt/ltr-runs.gikh writes #selector in Latin. #selector is a keyword of the REAL compiled keyword
>     # table, and FV section 5.4 says a keyword typed in Latin does not survive B->C->B, so verify must
>     # report it. That one fixture therefore cannot be verify-clean under the real tables; it is left
>     # out of the "passes on fmt output" step and asserted separately (it must be reported).
>     used = 0
107,108c112,120
<         write(os.path.join(out, "fmtdir", os.path.basename(f)), decode(read(f), os.path.basename(f)))
<     print("%d" % len(files))
---
>         base = os.path.basename(f)
>         if base == "ltr-runs.gikh":
>             write(os.path.join(out, "latin", base), decode(read(f), base))
>             continue
>         write(os.path.join(out, "fmtdir", base), decode(read(f), base))
>         used += 1
>     if not os.path.isfile(os.path.join(out, "latin", "ltr-runs.gikh")):
>         fail("fmt/ltr-runs.gikh does not exist")
>     print("%d" % used)
158a171,188
> elif cmd == "expect-latin":
>     outfile, path = sys.argv[2:4]
>     lines = read(outfile).split("\n")
>     if lines and lines[-1] == "":
>         lines.pop()
>     if len(lines) != 2:
>         fail("ltr-runs: expected exactly one problem line and the summary, got %d lines: %s" % (len(lines), lines[:4]))
>     m = re.fullmatch(re.escape(path) + r':([0-9]+):([0-9]+): B' + chr(0x2192) + 'C' + chr(0x2192) + 'B changes "selector" to "([^"]+)"', lines[0])
>     if not m:
>         fail("ltr-runs: the problem line is not '<file>:L:C: B->C->B changes \"selector\" to \"<Yiddish>\"': %r" % lines[0])
>     if int(m.group(1)) != 5:
>         fail("ltr-runs: the problem is on line %s, expected 5 (the #selector line)" % m.group(1))
>     to = m.group(3)
>     if not any(0x5D0 <= ord(c) <= 0x5EA for c in to) or any(ord(c) < 0x80 and c.isalpha() for c in to):
>         fail("ltr-runs: the replacement %r is not a Yiddish word" % to)
>     if lines[1] != "1 problems in 1 of 1 files":
>         fail("ltr-runs: the last line is %r, expected '1 problems in 1 of 1 files'" % lines[1])
>     print("ltr-runs: %s" % lines[0].replace(path, "<file>"))
214a245
> [ "$nfmt" -ge 19 ] || fail "only $nfmt fmt fixtures were used for the pass step, expected at least 19"
217a249,258
> # The excluded fixture: a Latin #selector (a keyword of the real table) is reported, and only that.
> LD="$WORK/v/latin"
> "$GBIN/gikh" fmt "$LD" > "$WORK/lfmt.out" 2> "$WORK/lfmt.err" < /dev/null
> status=$?
> [ "$status" -eq 0 ] || { head -n 5 "$WORK/lfmt.err"; fail "gikh fmt on fmt/ltr-runs exited $status"; }
> "$GBIN/gikh" verify "$LD/ltr-runs.gikh" > "$WORK/lv.out" 2> "$WORK/lv.err" < /dev/null
> status=$?
> [ "$status" -eq 1 ] || { head -n 5 "$WORK/lv.out" "$WORK/lv.err"; fail "gikh verify on fmt output of ltr-runs exited $status, expected 1 (a Latin keyword of the real table, FV 5.4)"; }
> python3 -I "$WORK/tool.py" expect-latin "$WORK/lv.out" "$LD/ltr-runs.gikh" || exit 1
> 
```

## Real run (exit codes and last lines)
```
W05.1 exit 0 : 81 files: the second run changed none; the first run changed all 20 fmt inputs
W05.2 exit 0 : gikh fmt - reproduced the .expected bytes of 19 fixtures (letters replaced by U+05D0 on both sides)
W05.3 exit 0 : all four W04 build fixtures round-trip byte for byte through the real tool
W05.4 exit 0 : gikh verify named all four problems, a real non-official spelling, passed on fmt output and rejected both usage errors with 64
W05.5 exit 0 : prepared text: 12 U+05F4 and 12 U+0022 in order, output is the input plus markers only
W05.6 exit 0 : the unformatted file was rejected by swift build, transpile-for-build and compile with the fmt message; the repository is unchanged
W05.8 exit 0 : compiled spelling table is current (933 lines)
```
W05.4 also printed: `verified 19 files: no problems` and the ltr-runs line above.

## Leftovers and status
- `find Tests Spikes scripts \( -name .build -o -name .swiftpm \) -type d` in the implementer's tree: empty (before and after).
- `git status --porcelain` there: 20 lines before, identical after (recorded in `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w05-checks/impl-status0.txt`).

## Negative demonstrations against the real tool (scratch copy of the fixtures, `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w05-checks/neg/root`)
Setup: scratch root = copy of `Tests/Fixtures` and the generated tables; a `swift` shim reports the locked suite as passed (not under test) and runs every other call for real against the implementer's tree; a `gikh` shim execs the real binary. Controls (unmodified scratch): W05.2 and W05.3 pass.
1. One `⟨PDI⟩` removed from the scratch `fmt/code.expected`: W05.2 FAILS: `gikh fmt - on fixture code differs from its .expected (raw bytes): ...code.out ...code.exp differ: char 32, line 1`.
2. The real `gikh to-yiddish` output with one U+2067 (RLI) removed (shim): W05.3 FAILS: `B→C→B of the build fixture hello-package does not reproduce it byte for byte: ...back.gikh ...main.gikh differ: char 4, line 1`.
The implementer's tree was unchanged afterwards (status identical, no .build/.swiftpm under lock roots).

## SHA-256
```
461c26410a323db09614540990044b137d9823f970c0b57ef2393b68e43bf33b  scripts/checks/W05.1.sh
9dfaff5fd7f202c1dc739b3f4653e6122b82ae752966e2e996a227a9a8535307  scripts/checks/W05.2.sh
c25495759a45c56fef045b57e6f89fb31bb12a19c6aa07ad30b005625cb49d01  scripts/checks/W05.3.sh
e426fab067b5d5599d296a155d8948930b4dd99a7fdf4754dc53453aa36bccf7  scripts/checks/W05.4.sh
7019af1821cbd94b812f0474feae127bb5b4d03eeed0d3bb2d2ea84bc9fbfa0a  scripts/checks/W05.5.sh
f8cea4abd9b211e8a75d5b6020422dcad72567e52ea583a710c62879500e3fcd  scripts/checks/W05.6.sh
d06ea4a967d3f562cebff26967b7279b1589bf15bcda18f5c4b4581a7e6dd070  scripts/checks/W05.8.sh
```

VERDICT: ALL SEVEN PASS
