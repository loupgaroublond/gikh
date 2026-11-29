# Spikes/bibliotek-implicit: the implicit import of the standard-library wrapper (W07.2 step 4)

A plugin package like `Spikes/plugin-hello`, with one executable target `hello` whose only source is
`Sources/hello/main.gikh` (Mode B, in `gikh fmt` form: it was written by a script from explicit code
points and passed through `gikh fmt`, which leaves it unchanged). It has **no `import` line** and uses
`״שטריקל` (the Yiddish name of `String`) and `print`. The target depends on the umbrella product
`ביבליאָטעק`, so the plugin must add `_GikhImplicitImports.swift` with `@_exported import <compiled
name of the Swift group's wrapper>` (docs/bibliotek-generator.md section 16.1 item 3); without it the
build fails with "cannot find type".

`scripts/checks/W07.2.sh` does not build this directory: it builds a copy in a temporary directory
(`path: "../.."` rewritten to the repository it checks), so nothing is left here. It requires that the
build succeeds with warnings as errors, the program prints `expected-output.txt`, the plugin output
directory holds `_GikhImplicitImports.swift` with exactly the two lines of section 16.1, the
Mode C file starts with a `#sourceLocation` line, its line 2 is the translation of `main.gikh` line 1
and it has no `import` line. The Yiddish name used here must be the manifest's Yiddish name for
`Swift` / `String` (the check verifies it).
