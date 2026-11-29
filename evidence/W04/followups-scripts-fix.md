# W04.7.sh / W04.8.sh fixes

Both scripts edited only in scripts/checks/ of .worktrees/w04-followups; the implementer's Sources/ and docs/ changes untouched.

## Diffs
```
26c26
< # The working directory holds lib/ (the wrapper library, built here) and, afterwards, only out/hello.
---
> # The working directory holds lib/ (the wrapper library, built here); gikh compile may add only out/hello.
31a32,33
> (cd "$WORK/cwd" && find . -mindepth 1 | LC_ALL=C sort) > "$WORK/before.txt"
> 
43c45
< printf '%s\n' ./lib ./lib/_פרוב_יסוד.swiftmodule ./lib/lib_פרוב_יסוד.a ./out ./out/hello | LC_ALL=C sort > "$WORK/want.txt"
---
> { cat "$WORK/before.txt"; printf '%s\n' ./out ./out/hello; } | LC_ALL=C sort > "$WORK/want.txt"
46c48
<     fail "the working directory holds something other than lib/ and out/hello after gikh compile"
---
>     fail "the working directory holds something other than what it held before plus out/hello after gikh compile"
49c51
< echo "gikh compile with relative -o, -I and -L built hello, which printed exactly expected-output.txt; only lib/ and out/hello are in the working directory and TMPDIR is empty"
---
> echo "gikh compile with relative -o, -I and -L built hello, which printed exactly expected-output.txt; gikh compile added only out/hello to the working directory and TMPDIR is empty"
2c2
< # name: a diagnostic's quoted English word becomes a keyword's Yiddish word only when the file's source map has that keyword (the W04_7_ rewriter tests; D-0039, task 0073)
---
> # name: a diagnostic's quoted keyword word is left alone only where the file uses it as a name and never as a keyword (the W04_7_ rewriter tests; D-0039, task 0073)
```

## Pass lines (NO_COLOR=1, GIKH_ROOT unset)
- W04.7.sh: gikh compile with relative -o, -I and -L built hello, which printed exactly expected-output.txt; gikh compile added only out/hello to the working directory and TMPDIR is empty
- W04.8.sh: 12 W04_7_ tests ran and passed

## Stray-file demonstration
A scratch copy (job tmp dir, W04.7.stray.sh) with `touch "$WORK/cwd/stray"` before the final listing prints the diff line `> ./stray`, then `the working directory holds something other than what it held before plus out/hello after gikh compile`, exit 1.

## Cleanliness
`find Tests Spikes scripts ( -name .build -o -name .swiftpm ) -type d` printed nothing. `bash -n` ok.

## sha256
ab2d7616fb8c9c4dbfc75143ea01566b1625e06d601f7df1022068cfb582f2d0  scripts/checks/W04.7.sh
cb2e86708687447d0beff04c8b397eda51e7debc9387d9b910c732655e1b14c2  scripts/checks/W04.8.sh

VERDICT: BOTH PASS
