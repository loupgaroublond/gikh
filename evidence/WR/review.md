# Independent review of the release phase (WR)

Reviewer: claude-opus-5-5. This is an independent session that wrote none of the work under review.
Date: 2026-12-15. Under review are the eight commits `attempt-003..zmszmtyt` (`bbe6d639` to `834666b0`),
with `docs/release.md`, `docs/install.md`, `docs/release-acceptance-spec.md`, `evidence/WR/report.md`,
D-0147, D-0149, D-0150, D-0162 and task 0192 read as context. Scratch work was done in a job directory
outside the repository and was deleted at the end. Paths below use `~` for the home directory.

## What I ran and what I only read

**Ran**
- `scripts/release/check.sh` for WR.1, WR.2, WR.3, WR.5 and WR.6 in this workspace. WR.4 was not run
  because it installs and uninstalls with Homebrew, and a `gikh` formula is installed, which it refuses.
- `python3 -I scripts/testlock.py verify`.
- `docs/install.md`, followed as rendered for the run (`~/gikh-acceptance-…/work/INSTALL.md`) against
  the installed formula (`gikh 0.1.0` from the tap `gikh-local/gikh`) and the run's local release.
  I built two projects of my own: a SwiftPM command-line probe and an XcodeGen SwiftUI app.
- Probes of class 3 (point c) with the installed `gikh`: a custom `main`, `CodingKeys`, ArgumentParser
  option names, a plain `@main` type, and a SwiftData `@Model`.
- `gikh compile` from the Homebrew install.
- A trimmed copy of the released package (Examples, Tests, Spikes, evidence, tasks, docs, scripts,
  tools, release, bibliotek and lexicon removed). I built against it as a dependency and loaded it as a
  root package.
- The session's built `cli` (`work/cli/DerivedData/Build/Products/Debug/cli`), run on files I wrote:
  every subcommand, the help output and the error cases.
- Text scans of the committed evidence, of the run's five session transcripts (left in place, read
  only) and of the released tree, looking for account names, email addresses, home paths, session ids,
  repository paths and reads of `Examples/`.

**Only read:** WR.4, `acceptance.sh`, the formula template, `local-release.sh` (except through WR.2,
WR.3 and the run's own outputs), the plugin change, and `Package.swift`.

**Not done:** no `brew` install, uninstall, tap or untap. No GUI launch. No network requests other than
SwiftPM fetching the three public GitHub dependencies it already had cached, and one `cli fetch` of an
`.invalid` host, which never resolves.

## Findings, most severe first

### F1. The committed evidence leaks the account name, and WR.5 now fails on `attempt-003`'s candidate tree (blocks the merge)

`scripts/release/check.sh WR.5` on this tree (commit `834666b0`) gives:

```
FAIL WR.5: 1 problem(s)
  evidence/WR/acceptance/tmux.log holds a home-directory path (/Users/<the account name with one letter missing>/)
```

The committed `tmux.log` is a scrape of the tmux pane. Its redraws garble paths, so the collector's
literal replacement of `$HOME` misses them. Someone fixed the exact account name by hand afterwards and
left four garbled forms. Three hold the account name minus one letter, and one holds it minus its last
letter (lines 8208, 10270, 11671 and 14499). Two forms read `/Usrs/user/` and one reads `/User/user/`.
These are the hand-replaced ones, so the file was edited by hand after collection, which the commit
message does not say. The same file also holds:
- the acceptance session's id (line 3611);
- seven `/private/tmp/claude-<uid>/…` paths;
- the banner line naming the user's Claude plan;
- the Claude Code version.

The collected transcript (`transcript.jsonl`) was kept out of the repository by hand. I confirmed why.
Each of the five session JSONLs of the run (the main session and four teammate sessions) holds the
user's email address 3 times and the account name 691 to 1414 times, mostly in paths and in the
encoded project directory name. The raw `tmux.log` in the run directory holds the account name twice
and no email. `evidence/WR/report.md` states "WR.1 to WR.5 pass". That was true at `4446555c`. It stopped
being true when the evidence commit `834666b0` landed, and nobody re-ran WR.5.

**What the collector and WR.6 should do:**
1. **Do not commit raw transcripts at all**, neither the JSONL nor the pane scrape. Keep them in the run
   directory (outside the repository) and commit only the facts derived from them. The collector, a
   locked script, should compute those facts over **every** session JSONL of the run and write them to
   `evidence/WR/acceptance/facts.json`. The facts are:
   - which `brew` commands were run (taken from `tool_use` inputs, not from text);
   - the absolute paths read or listed outside `work/` and the run's `release/`;
   - counts of the repository path, `Examples/` and `checkouts/gikh/Examples`;
   - the sha256 of each transcript, so a later reviewer with access can match them.

   The run's own sessions live in the project directory `~/.claude/projects/<encoded work dir>/`, which
   holds one JSONL per session. The collector reads only `$SESSION_ID.jsonl` today.
2. **Scrub with a deny list, then refuse.** After collecting, scan every collected file for these items,
   and fail the collection with a non-zero exit, instead of replacing silently, if any remain:
   - `id -un` in any case, including the `-Users-<acct>-` encoding;
   - `git config user.email`, and any email address outside an allow list (`*@example.invalid`,
     `noreply@anthropic.com`);
   - `hostname -s`;
   - UUIDs;
   - `/private/tmp/claude-`, `/var/folders/`;
   - `/Users/` and `/home/`.

   The orchestrator then sees the failure instead of fixing things by hand.
3. **WR.6 reads only committed files** (`facts.json`, `products.tsv`, the projects), so it never depends
   on a file that cannot be committed. WR.5's home-path scan should cover the same deny list. Today it
   catches only the `/Users/<x>/` form.
4. Delete the committed `tmux.log`, or replace it with a short excerpt that has been scrubbed and
   checked. Removing it from the tip is enough for `attempt-003`. If this history is ever published, the
   commit `834666b0` still holds it (see F2).

### F2. The released package is the whole repository, including the account name in 174 files (blocks a public release)

`local-release.sh` tags `jj file list`, every tracked file. Its tree is identical to commit `4446555c`
(tree `6872888f`); I checked this, so the run did test the committed state. That tree has 2890 files
and 45 MB, and the tarball is 9.9 MB. Every project that depends on the package clones all of it into
`SourcePackages/checkouts/gikh/`:

| Directory | Files |
|---|---|
| `evidence/` | 1167 |
| `Tests/` | 966 |
| `scripts/` | 251 |
| `tasks/` | 212 |
| `Examples/` | 99 |
| `Spikes/` | 44 |

`CLAUDE.md`, the handover, `DECISIONS.md` and `QUESTIONS.md` come with it. This contradicts the user's
ruling that the example apps are not published (D-0150 item 4). **174 files under `evidence/` hold the
home path with the account name.** No file outside `evidence/` does. Every user's checkout and the
Homebrew tarball would carry them. There is also **no LICENSE file** in the repository.

**What a release must contain:** `Package.swift`, `Sources/` (`CIndexStore`, `GikhCore`, `gikh`, the
wrapper modules), `Plugins/`, `README.md`, a `LICENSE`, and the install page. `Package.resolved` is
optional, because SwiftPM ignores it for dependencies.

**What breaks without the rest.** I removed Examples, Tests, Spikes, evidence, tasks, docs, scripts,
tools, release, bibliotek and lexicon (118 files left) and tested what remains:
- **As a dependency, nothing breaks.** The SwiftPM probe built and ran against the trimmed copy by
  `file://` URL. The lexicon is compiled into `gikh`, and the plugin reads nothing from the package
  tree.
- **As a root package it fails.** `swift package describe` on the trimmed tree fails with a misleading
  error: `error: target at '…/Sources' contains mixed language source files; feature not supported`.
  The cause is the missing `Tests/GikhCoreTests` of `.testTarget(name: "GikhCoreTests")`. Adding a
  one-file placeholder directory made it succeed. The formula builds the tarball as a root package
  (`swift build --product gikh`), so **a trimmed tarball breaks the formula** unless the release's
  `Package.swift` drops the test target.

**How to make it.** SwiftPM clones the whole repository at the tag, so a release branch in this
repository does not trim the clone. Use a separate release repository whose history holds only release
commits. `local-release.sh` can already generate one. Instead of `jj file list` it should copy an
allow-list (the list above), rewrite `Package.swift` without the test target, add LICENSE, and record
the source commit id in the release commit's message. Today the commit says only "Gikh 0.1.0" and does
not link to the source. It should then make the tarball from that same tree.

Publishing this repository itself would publish `evidence/` and its full history, including the
account name in 174 files and the `834666b0` transcript scrape. The separate release repository avoids
that.

### F3. Names that must stay English are translated, and the failure is silent (blocks a public release; the newcomer's worst trap)

I reproduced every class-3 case with the installed `gikh 0.1.0` in a project of my own (point c):

| Case | What `to-yiddish` does | What happens |
|---|---|---|
| `static func main() async` in an `@main AsyncParsableCommand` | `main` becomes `הױפּט`, with no warning | **Silent.** The build succeeds. `print("custom main ran")` in the custom `main` never prints, because ArgumentParser's default `main()` runs instead. |
| `static func main()` in a plain `@main struct` | `main` becomes `הױפּט` | **Wrong error.** `'Hello' is annotated with '@הױפּט' and must provide a main static function …`, and the compiler's fix-it says to add exactly the function that is already there. |
| `enum CodingKeys: String, CodingKey { case title = "name"; case count = "amount" }` | it becomes `״קאָדירנדיק־שליסלען` | **Silent.** `--json` printed `[{"טיטל":"hello","צאָל":0},…]`, so the custom keys `name` and `amount` were ignored. |
| `@Option(name: .shortAndLong) var count`, `@Flag var json` | the property names are translated, so the flags become `-צ, --צאָל` and `--דזשסאָן`, and the command name becomes `״געצײַג` (with the gershayim) | **Silent at build time.** `probe hello --count 2` fails with `Error: Unknown option '--count'`, and the user has to read `--help` to find the Yiddish flags. The spec requires English flags. The session used `.customLong("top")` and `.customShort("t")`, which `to-yiddish` also translates, so they were put back in English by sed. |
| `@Model final class Book { var title; var count }` (SwiftData) | the class and its properties become Yiddish | **The build succeeds, then the program crashes at run time** with `NSInvalidArgumentException … attempt to insert nil object from objects[4]` (exit 134). The library session hit the same crash and kept all its model names in English: 100 of the 118 names it left. |

The transpiler already knows that some names are protocol requirements and must stay English. For
example, `static let configuration` stays `configuration` in the generated Swift. `main` of an `@main`
type, `CodingKeys`, and the property names of ArgumentParser and `@Model` types need the same treatment,
or at least a warning. None of this is in `docs/install.md` §6, and the spec tells the session to keep
English names "only where INSTALL.md's troubleshooting section says they must stay".

### F4. Gaps in the wrapper library: a 40-line app hits one, and the documented workaround does not survive a round trip (blocks a public release)

My own SwiftUI app, which I did not take from the spec, failed on its first build:
`error: incorrect argument label in call (have '_:אײַדי:_:', expected '_:id:_:')` for
`List(items, id: \.self)`. That is one of the most common SwiftUI calls. My ArgumentParser probe failed
on `parseAsRoot`, `exit(withError:)` and `ParsableCommand.run()`. The fix in `install.md` §6 works: write
the name in English in the `.gikh` file, run `gikh fmt`, and rebuild.

The fix is **not durable**. `gikh to-english` followed by `gikh to-yiddish` turned the English `id:`
back into `אײַדי:`, so the build breaks again. Install §2 describes a loop of "convert again". Any
reconversion silently undoes every hand fix. The session saw this and invented per-program
`english-names.sed` files that it re-applied after each conversion. A stranger needs one of two fixes:
- `to-yiddish` keeps a member English when no wrapper exists. The wrapper manifest is known when
  `to-yiddish` runs.
- A per-project list of names to keep in English that `to-yiddish` honours.

### F5. WR.6 could pass for a run that cheated or failed (before task 0192 is closed)

WR.6 passes on the committed evidence. What it actually verifies:
- **`STATUS` is `DONE`.** The session writes this about itself.
- **There are five directories, each with `.gikh` files and no `.swift` files.** This checks the final
  tree only. Nothing ties the built products to these sources. A session that built from English
  `.swift` files and then deleted them passes.
- **`products.tsv` lists a product for each program.** The collector writes it from any `.app` with a
  `Contents/MacOS` directory, or any executable, found in `DerivedData/Build/Products/Debug`. It does not
  check the build log, `** BUILD SUCCEEDED **`, timestamps against the sources, or that the plugin ran.
- **The transcript matches `brew (install|reinstall) [\w/-]*gikh`.** This matches the text of
  `INSTALL.md` itself whenever the session reads it, so a run that never installed anything passes.
  Today the check reads only the scraped `tmux.log`.
- **`repo-mentions.txt` is 0.** The collector counts the **collecting checkout's** path (a workspace
  under `.worktrees/`) in the main session's transcript only. It does not count the main checkout's
  path, `~`-relative forms, or the four teammate sessions, which did most of the work. Above all, the
  example apps' full sources were one `ls` away in every project, at
  `DerivedData/SourcePackages/checkouts/gikh/Examples/` (F2), and nothing counts reads there. I scanned
  all five transcripts. They have **0** mentions of the repository path and **0** of `Examples/`. The
  only `checkouts` paths are compiler command lines in build output. **This run did not cheat**, but
  WR.6 could not have told.

What WR.6 should check:
- Rebuild the five collected projects from `evidence/WR/acceptance/projects/` in a clean temporary
  directory against the release (`xcodegen generate`, `xcodebuild`), and require `BUILD SUCCEEDED` and
  the products. This is the only check that ties sources to products.
- The `facts.json` of F1, with the brew command taken from a `tool_use` input.
- `brew list --versions gikh`, and the install receipt's time after `STARTED`, both recorded at
  collection time.
- Zero reads of `Examples/` anywhere, across all sessions.

### F6. `gikh compile` does not work in the Homebrew install, and its hint names the umbrella

```
$ gikh compile c-yi/main.gikh -o c-yi/prog
…/main.gikh:1:13: error: no such module '״יסוד'
gikh: note: ביבליאָטעק is not linked: no built library next to gikh in /opt/homebrew/Cellar/gikh/0.1.0/bin;
build it with 'swift build --product ביבליאָטעק' in the Gikh package, or pass --bibliotek <dir>
```

`gikh --help` from Homebrew advertises `compile` alongside internal commands that make no sense to a
user: `transpile-for-build`, `target-facts`, `bridge`, `audit`, and `fallbacks --check <tasks-directory>`.
The report lists the `compile` problem as "not tested". Either fix `compile` for an installed `gikh`, or
hide it and the internal commands from the public help.

### F7. Version skew: no check and no warning, and a skew can be a hard build error (a warning is owed)

The design rests on "the two never meet". They do meet: the Homebrew `gikh` writes the files
(`to-yiddish`, `fmt`), and the package's `gikh` reads them. The build refuses any file not in its own
`fmt` form ("this file is not in gikh fmt form"), and the lexicon decides which Yiddish names resolve.
Two cases follow:
- A Homebrew `gikh` 0.2.0 whose `fmt` output or lexicon differs breaks the build of a project pinned to
  0.1.0.
- A brew upgrade can break a project that never changed its pin.

D-0162 changed `fmt`-related rules today, so this will happen between the first two releases. The
user's ruling allows a warning, and one is owed. When `--project` is given (or a `Package.resolved` or
`*.xcodeproj/…/Package.resolved` is found upward), Homebrew's `gikh` should read the pinned `gikh`
version and warn on a mismatch. That costs nothing at build time.

### F8. The decision log and test locking are not done (blocks the merge)

- **Choices C1 to C9 are not in `DECISIONS.md`.** The report says "the orchestrator records them", and
  none of the eight commits does. C3 matters most: the umbrella product `ביבליאָטעק` remains a public
  product reachable from outside (`Package.swift` line 27), against the user's ruling of D-0147 item 2.
  The deviation may be fine, but it must be recorded as tentative, with the follow-up task.
- **The 12 new scripts under `scripts/release/` are unlocked.** `testlock.py verify` reports 12
  problems, all "file is not locked" for those files. All of them should be locked:
  - `checks/WR.1.sh` to `WR.6.sh`;
  - `check.sh`, `proof-build.sh`, `local-release.sh` and `render-install.sh`, which the checks run;
  - `collect-acceptance.sh`, which writes what WR.6 reads, so an edit to it changes WR.6's verdict;
  - `acceptance.sh`, for reproducibility.

  The fixtures in `evidence/WR/proof/` that WR.2 to WR.4 build should also be locked. They are test
  fixtures that happen to live outside `scripts/` and `Tests/`.
- **The checks were written by the lane that wrote the code under test.** The handover requires tests by
  a different subagent, written before the code. Commit `tlknplqs` mixes `scripts/` (checks) with
  `docs/` and `evidence/`, while the handover wants tests committed on their own.
- No commit of the eight touches `Tests/`, so none mixes `Tests/` with other paths.

### F9. The local release computes the wrong sha256 for a hosted tarball (blocks a public release)

With `GIKH_TARBALL_URL=<host URL>`, `local-release.sh` still writes the sha256 of its **local**
`git archive`. A host's generated tag tarball is not byte-identical: it has different compression and
metadata. `brew install` would then fail with a SHA-256 mismatch. The report warns about this in prose,
but the script does not handle it. The script should either download the URL and hash the download, or
publish the local tarball as a release asset and point `url` at it.

### F10. Smaller problems in `docs/install.md`, found by following it literally

1. **§2's `gikh to-yiddish Sources-en/ -o Sources/` writes `Sources/X.gikh`, but §3's SwiftPM layout
   needs `Sources/hello/`.** Followed literally, the SwiftPM target has no sources.
2. **"`--project .` reads and writes `לעקסיקאן.yaml`" is wrong.** Neither my three conversions nor any
   of the session's five wrote the file. `docs/release.md` §2 says the project dictionary "is where the
   author gives them Yiddish names". `evidence/WR/report.md` §3.2 says it accepts only existing lexicon
   words, so a newcomer cannot name `Notes` (`warning: no lexicon word for "Notes"`). Their only option
   is to rename their own types. The session did the same: `Place` became `Location` and `Reading`
   became `Sample`.
3. **"List only what your files import" plus "a module brings in the modules it builds on" misleads.**
   `״אַרגומענט־צעגלידערער` does not bring `״יסוד`. With only the ArgumentParser product, my probe failed
   with `error: unable to resolve module dependency: '_יסוד'`, which names an internal module the user
   has never seen. §5 should say which modules bring which.
4. **§6 is missing the class-3 cases (F3).**
5. **Missing guidance:** what to do in the Xcode IDE for the plugin trust prompt, beyond the
   command-line flag; how to start a project directory; and where to keep `Sources-en`.
6. **Requirements disagree:** the formula says `xcode: "27.0"`, while install.md says "Xcode 27.2 or
   later".
7. **The first-build claims are pessimistic on this machine.**
   - Measured: the SwiftPM probe took **31 s** (551 MB `.build`), and the XcodeGen app took **46 s**
     (711 MB DerivedData). WR.2 and WR.3 took 37 s and 39 s. The SwiftPM cache was warm, and the
     swift-syntax clone was already cached.
   - Claimed: `docs/release.md` §1.2 says "a few minutes, about 2 GB per project", and install.md says
     "a few minutes".
   - On a cold machine the swift-syntax clone dominates. The acceptance run's five projects used
     650 to 750 MB each (3.6 GB together).

With the fixes above applied, both of my projects built.

### F11. The acceptance environment was not fresh, and the launcher does not handle the trust prompt (for the record)

- The session saw the repository's own viewer: "other apps on this machine already claim the
  extension". The UTI `org.gikh.source` of the example viewer appears 8 times in `tmux.log`, and the
  session changed its `readableContentTypes` because of it.
- XcodeGen was already installed, and SwiftPM's caches were warm.
- Claude Code's "trust this folder" prompt appears at the start of `tmux.log`, and something outside
  the session answered it. `acceptance.sh` neither handles nor documents it.

Together these make the run's 41 minutes, and its build times, figures for a warm machine.

### F12. The spec is fitted to the wrapper's coverage (for the record)

`docs/release-acceptance-spec.md` contains no Hebrew-script text, quotes no example source line, and
names no example file. WR.5 checks file stems, and I found no Yiddish identifier. The session
implemented all five programs from it in about 41 minutes, so a stranger can implement from it.

However, its "Framework areas required" lists are the example apps' API inventory, which is exactly
what the wrapper covers (report §3.1). The acceptance run therefore measures the toolchain on the
surface it was built for. A stranger's first unscripted program hits gaps at once (F4). The spec's
detail (Plate Studio, 180 readings from 1 January 2026, a donut ratio of 0.6) mirrors the example apps'
structure closely. That is acceptable for a test of the release, but it is not evidence of general
usability.

### F13. The `cli` the session built: behaviour against the spec

I ran it on files of my own. These match the spec:

- **`count`:** two files, with mixed case, apostrophes and a trailing newline. Lines, words and
  characters were 2, 10, 52 and 1, 2, 11. Frequencies were sorted by count, then alphabetically.
  `--top`/`-t` worked. The longest word was the first of maximal length (`Don't`).
- **`count --json`:** pretty-printed, with keys sorted by scalar and Yiddish key names.
- **`total`:** 3, 12, 63, with a maximum of 10. Its error for a non-report JSON file was correct.
- **`replace`:**
  - plain mode, including a search for `a.`, which correctly found 0 matches;
  - `--ignore-case`;
  - `--expression`;
  - an invalid regex, which named the regex and exited 1;
  - `--write`, which printed only the replacement count and left no temporary file.
- **`convert`:** all four styles, with no trailing newline.
- **`report`:** hidden files and `.md` files were skipped, names were sorted, and the date came out as
  `שבת, 14 מערץ 2026 (2026-03-14)`. A bad date was an error.
- **`fetch file://`:** the title had its whitespace collapsed. Script and style were removed, only
  `&amp;` and `&quot;` were decoded, and `--excerpt-length` worked.
- **Errors:** a missing file and a non-UTF-8 file each gave a one-line `טעות: …` and exit 1. Help
  exited 0.

These deviate from the spec:
- **A network failure is reported as an invalid address.** `fetch https://example.invalid/x` printed
  `טעות: אַן אומגילטיקע אַדרעס: https://example.invalid/x`, but the URL is valid; it is a DNS failure.
- **ArgumentParser's usage errors print one general message** without the offending value. For example,
  `convert bogus` prints `פֿאַלשע אַרגומענטן; זעט cli help פֿאַר הילף.`
- **English remains in the help output.** The value placeholders `<top>` and `<subcommand>` are
  English. The Yiddish headings were made by replacing text in the rendered help.

I could not test the HTTP-status path offline. Overall the behaviour matches the spec except for those
small points.

### F14. The branch needs a rebase before merging (housekeeping)

The WR chain is based on `da25fc4e`. Since then `attempt-003` has moved one commit, to `beaa1731`
(D-0161 widened). Because of that, `jj diff --from attempt-003 --to 834666b0` shows `DECISIONS.md` and
`PROGRESS.md` reverting that commit. The eight commits themselves do not touch either file, so a rebase
will not conflict.

## The exit checks

| Check | Run? | Result here | Could it pass while the thing it claims is broken? | Verdict |
|---|---|---|---|---|
| WR.1 | ran | PASS | Partly. It checks names, kinds and targets in `dump-package`, but not that the products build, and it allows the umbrella product. | Real, narrow |
| WR.2 | ran | PASS (37 s) | It builds by **path** against the working tree, with a single product (`״יסוד`). Files the release would miss are not exercised; WR.4 covers the release. It rejects unexpected diagnostics, which is good. | Real |
| WR.3 | ran | PASS (39 s) | It uses one product (`״גיך־ו״י`) and checks `BUILD SUCCEEDED` and the executable in the `.app`. | Real |
| WR.4 | read only | — | It tests the **untrimmed** release (F2). Its claim that uninstalling "leaves nothing" is not asserted, since the cleanup is unchecked and Homebrew's download cache remains. The round trip and `brew test` are good. It refuses to run while `gikh` is installed. | Real for what exists today, not for a publishable release |
| WR.5 | ran | **FAIL** (F1) | The home-path scan matches only `/(Users\|home)/<x>/`, not account names, emails, UUIDs or encoded paths. The spec check covers file stems and Hebrew script, not identifiers. | Real, too narrow; failing now |
| WR.6 | ran | PASS | **Yes** (F5). `STATUS` is self-reported, the products are not tied to the sources, the brew regex matches the install doc's own text, and the repository-read check covers one transcript of five and misses the package checkout's `Examples/`. | Not a real check yet |

## Point c: English names left in the session's Yiddish sources

The counts in `latin-names.tsv` (231 occurrences in all) break down as follows:

| Class | cli | recipes | charts | library | viewer | Total |
|---|---|---|---|---|---|---|
| 4a. Counter artifact: `_`, the Swift wildcard, which is not a name | 14 | 13 | 13 | 9 | 13 | 62 |
| 4b. Counter artifact: text inside regex literals `#/…/#` (`s`, `S`, `b`, `title`, `script`, `style`, `amp`, `quot`) | 23 | 0 | 0 | 0 | 0 | 23 |
| 1. A framework member the wrapper lacks (`exit`, `exitCode(for:)`, `fullMessage(for:)`, `isSuccess`, `parseAsRoot`, `run`, `standardError`, `write`; `bottom`, `sidebar`; `modelContainer`, `autosaveEnabled`, `scenePhase`, `active`, `removeAllActions`, `onDeleteCommand(perform:)`, `search(text:)`; `NSColor`, `NSEvent`, `textColor`, `NSRange(location:length:)`, `mouseDown(with:)`, `filenameExtension`, `autoresizingMask`, `width`, `maxSize`) | 11 | 2 | 0 | 9 | 13 | 35 |
| 2. The project's own names with no Yiddish word | 0 | 0 | 0 | 0 | 0 | 0 |
| 3. Names `to-yiddish` translated though they must stay English: `main` (1); `customLong`/`customShort` (8), used only to force English flags; the SwiftData schema names `Book`, `Author`, `Tag`, `name`, `author`, `rating`, `pageCount`, `status`, `isFavorite`, `tags`, `summary`, `publicationDate`, `books`, `birthYear` (100) | 9 | 0 | 0 | 100 | 0 | 109 |
| 4c. A standard-library name with no lexicon word (`Never`) | 2 | 0 | 0 | 0 | 0 | 2 |
| **Total** | 59 | 15 | 13 | 118 | 26 | 231 |

Notes on the table:
- **Real English names:** 146 occurrences (classes 1, 3 and 4c). The other 85 are the counter's own
  errors; it should skip `_` and regex literals.
- **Class 2 is 0 because the sessions renamed their own types to lexicon words** (`Place` to `Location`,
  `Reading` to `Sample`), not because the toolchain helped. That cost is invisible in the count.
- **More class-3 English hides in string literals the counter skips:** `commandName: "count"`, the
  option names, and the enum raw values `"upper"` and the others.
- **`CodingKeys` (class 3) does not appear** because the session dropped its custom `CodingKeys` enum
  after it was silently ignored. Its JSON keys are the Yiddish property names.

**What a newcomer hits first, ranked:**
1. **A missing wrapper member in the first ordinary program** (class 1). For example `List(_:id:)` fails
   in a 40-line app. The error is loud, but it names a Yiddish label, and the fix is lost on the next
   conversion (F4).
2. **Their own type names stay English** ("no lexicon word for …"), and no project dictionary can fix
   that (F10.2).
3. **CLI flags come out Yiddish** (`--צאָל`) with no warning. Discovered at run time.
4. **A custom `main` is silently ignored** under ArgumentParser, or gives a self-contradicting error in a
   plain `@main` type.
5. **A custom `CodingKeys` is silently ignored**, giving wrong JSON keys. This is found only when
   another program reads the JSON.
6. **Yiddish names in a SwiftData `@Model` crash at run time.**
7. **A dependency on one wrapper product does not bring Foundation's**, and the error names `'_יסוד'`.
8. **`gikh compile` from Homebrew does not work** (F6).

## Point 7: the verdict on the phase

**Merging into `attempt-003` as "works locally, not published".**

The engineering is sound. The plugin running the package's own `gikh` is right: it works without
Homebrew, works under Xcode's sandbox, and makes the build reproducible. The per-module products work,
and I built an app against two of them (`״גיך־ו״י` and `״באַאָבאַכטונג`). The local release, the
formula and the proofs work. The run built five real programs from `.gikh` sources, and the `cli`
behaves as specified. The released tree is exactly a committed tree.

These block the merge:
1. **F1.** The committed `tmux.log` holds the account name (garbled), a session id, uid paths and the
   plan banner, and WR.5 fails on the tip. Remove the file, or replace it with a scrubbed excerpt that
   passes WR.5. Fix the collector to scrub with a deny list and refuse what remains, and to commit
   derived facts instead of transcripts. Re-run WR.5 and WR.6.
2. **F8.** Record C1 to C9 in `DECISIONS.md`. Mark C3 (the umbrella kept, against D-0147) and the
   version-skew position tentative.
3. **F8.** Lock the 12 `scripts/release/` files and the `evidence/WR/proof/` fixtures through the lock
   process, in a commit of their own.
4. **Correct `evidence/WR/report.md`.** WR.5 fails after the evidence commit. `gikh compile` from
   Homebrew is broken, not untested. The tmux log was edited by hand.
5. **F14.** Rebase onto `beaa1731`.

These do not block the merge, but block **closing task 0192**:
- WR.6 rebuilds from the collected sources and reads `facts.json` taken from all session transcripts
  (F5).
- The orchestrator's screenshots of the four GUI apps, which task 0192's acceptance names, are not in
  `evidence/WR/`.

**What stands between this and a public release, ranked:**
1. **A trimmed release in a separate release repository** generated by `local-release.sh`, with
   `Package.swift` without the test target, a LICENSE, and the tarball made from the same tree (F2).
   Do not publish this repository's history: `evidence/` and commit `834666b0`.
2. **Class-3 fixes in `to-yiddish` (F3).** Keep `main` of `@main` types, `CodingKeys`, and the names of
   ArgumentParser-derived properties and `@Model` types in English, or at least warn. These are the
   silent failures.
3. **Wrapper gaps (F4).** `to-yiddish` keeps a member English when no wrapper exists, or a per-project
   keep-English list survives reconversion. The wrappers should also grow beyond the example apps'
   inventory, starting with the cases above.
4. **The publication values.** The formula's `url`, `sha256` (computed from the hosted file, F9),
   `homepage` and a `license` stanza. The install page's four tokens: the package URL, the tap name, the
   tap URL and the version. A public `homebrew-gikh` tap repository. The tag `0.1.0` in the release
   repository. Also: a minimum macOS in the formula; Xcode 27.0 or 27.2, made consistent.
5. **The version-skew warning** in Homebrew's `gikh` when a project pins a different package version
   (F7).
6. **`gikh compile`** fixed for an installed `gikh`, or hidden; the internal subcommands removed from
   the public help (F6).
7. **The `install.md` fixes** (F10) and troubleshooting entries for F3.
8. **Optional:** bottles and a binary artifact bundle, so a first build does not compile swift-syntax.

On the formula (point 4, read only):
- It builds from source only (no bottle block) with the system Swift, has no Homebrew dependencies,
  and runs a sensible test.
- Homebrew's strict audit would object to the missing `license`. The `desc` repeating the formula's
  own name, and the removal of Homebrew's compiler shims from `PATH`, are things a homebrew-core
  reviewer would question; that is acceptable in an own tap.
- The build fetches its three dependencies from GitHub at install time. This is usual for SwiftPM
  formulae.

VERDICT: APPROVE WITH CHANGES
