# W11 wontfix reproducers (task 0228)

One directory per fallback task: `repro.swift` (the Yiddish route, written the way the generated library and B→C
would write it), `compiler.txt` (the exact command and the compiler's output), `attempts.txt` (the other forms tried,
each `attempt-*.swift`, with its output), `run.txt` (behaviour of the attempts that compile, from `run-*.swift`), and
a `README.md` with the verdict. Regenerate everything from a clean scratch copy with
`bash evidence/W11/wontfix/run.sh <scratch-dir-outside-the-tree> [ids]` (it refuses a toolchain other than Apple Swift
6.4.4, swiftlang-6.4.4.3.6, SDK MacOSX27.3, Swift language mode 6). Tasks 0059, 0060, 0092 and 0099 are NOT closed:
see the READMEs of those directories and `0228-report.md`.
