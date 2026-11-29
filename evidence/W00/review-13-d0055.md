# Review 13: D-0055, a lock change to three `Package.resolved` fixtures

Reviewer: claude-opus-5-5, independent of the W07 implementer.

How I worked:

- I made no jj or git writes and edited no tracked file except this one.
- I reproduced the result on a scratch copy of `.worktrees/w07-impl`: `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/d0055-review/tree`, made with `rsync` without `.build`, `.git`, `.jj`, `.swiftpm` or `.claude`. I deleted the copy afterwards.
- I built nothing inside any workspace. There is no `.build` or `.swiftpm` under `Spikes/` or `Tests/` of the main checkout or of w07-impl.

## 1. Is the change forced and reproducible?

Yes, on both counts.

**The starting point.**

- In the scratch copy, the three files were the locked originals: `af69df40…`, `c696d6d6…`, `539250bb…`. These are the same as `Tests/tests.lock:10,13,116` and as the main checkout.
- Each of the three fixtures depends on the root package by path:
  - `Spikes/plugin-hello/Package.swift`: `path: "../.."`
  - `Spikes/plugin-error/Package.swift`: `path: "../.."`
  - `Tests/Fixtures/W04/builds/hello-package/Package.swift`: `path: "../../../../.."`
- The root manifest in w07-impl adds `.package(url: "https://github.com/apple/swift-argument-parser.git", exact: "1.8.2")` (`git -C .worktrees/w07-impl diff -- Package.swift`).

**A resolve from the original files.** I ran `swift package resolve` in each fixture of the scratch copy, starting from the original file. SwiftPM printed "Creating working copy for …swift-argument-parser… resolved at 1.8.2" and rewrote each file. The results are byte-identical to the proposed files:

| Fixture | Result SHA-256 |
|---|---|
| plugin-hello | `6baa75ae…` |
| plugin-error | `3d2523c9…` |
| hello-package | `652f2274…` |

**A second resolve from nothing.** I deleted `.build` and `Package.resolved` in each fixture and resolved again. All three results were byte-identical to the proposed files again.

**The same rewrite happens through a build, and W01.4 catches it.** I ran `GIKH_ROOT=<scratch> bash scripts/checks/W01.4.sh` with the original `Spikes/plugin-hello/Package.resolved` in place:

- The script exited 1 with "the build changed files outside .build/ in Spikes/plugin-hello".
- After the build, the file was `6baa75ae…`, the proposed bytes.

So the locked original and the new root manifest cannot both stand. The change is forced.

## 2. Is the diff only the one pin?

Yes.

- Each diff is a single 9-line insertion. It adds the `swift-argument-parser` pin before `swift-syntax`, which is SwiftPM's alphabetical order by identity.
- I parsed both versions as JSON:
  - no old pin was removed or changed (`[x for x in old if x not in new] == []`);
  - the identities are now `swift-argument-parser`, `swift-syntax`, `yams`;
  - `"version" : 3` is unchanged;
  - **`originHash` is unchanged** in all three files.
- The unchanged `originHash` is expected. SwiftPM hashes the fixture's own direct dependency declarations, and those (a path to the root) did not change. The root package's own `originHash` does change (`17a9c738…` → `6e11ea81…`), because its manifest's dependencies changed. That root file is not locked: `tests.lock` has no root `Package.resolved`.
- **The pinned revision is the official tag.** `git ls-remote https://github.com/apple/swift-argument-parser.git 'refs/tags/1.8.2*'` returned only `6a52f3251125d74daf04fcbd5e6f08a75d074382 refs/tags/1.8.2`. There is no `^{}` line, so it is a lightweight tag, and the revision is the commit itself. That matches the pin.

## 3. Is anything weakened?

No.

- These files are lockfiles of fixtures, not assertions. No test or check asserts what they contain. I grepped `Tests/GikhCoreTests` and `scripts` for `originHash`, `"pins"` and `swift-argument-parser`, and nothing matched.
- Only two things refer to the files:
  - `tests.lock` holds their hashes;
  - `scripts/checks/W05.6.sh:13,93` checks that `hello-package/Package.resolved` exists and copies it into a temporary package. The copy works the same with the new content and avoids a resolve there.
- The checks that rely on these files keep proving the same thing. W01.4, W01.7, W04.4 and W04.6 build in place and assert "no file outside `.build/` changed". With the new files committed, that is true again, and those checks still catch any other new or changed file.
- **I reran W01.4** on the scratch copy with the three proposed files. It exited 0 with `plugin-hello built from one .gikh, printed exactly expected-output.txt, and left the tree unchanged`, and the generated `main.swift` had a `#sourceLocation`.
- The negative run in item 1 shows the check still bites.
- I did not rerun W01.5, W01.7, W04.4, W04.6 or W05.3. The implementer reports exit 0 for each (`.worktrees/w07-impl/evidence/W07/implementation-report.md:209-214`).

## 4. Is there a better alternative?

- **The root-package choice is the design's choice and has precedent.**
  - `docs/bibliotek-generator.md` §8.3 (w07-impl, lines 605-620) puts ביבליאָטעק in the root package, so W00.1 builds it. W07.2 checks it against the manifest, and the W09 apps depend on its product.
  - §3.3 (lines 127-130) requires a URL dependency for ArgumentParser.
  - D-0019 point 1 (`DECISIONS.md:423-426`) already decided that when the root's dependencies change, these fixtures' `Package.resolved` files are regenerated.
  - `docs/w04-test-plan.md:651-652` says outright that this "is then a lock change".
  - The swift-syntax dependency went the same way (`docs/mode-b-lexer.md:541-543`).
  - So this change follows recorded rules. It is not an improvisation.
- **The alternatives cost more than the lock change.**
  - Putting ביבליאָטעק in its own package contradicts §8.3, W07.2 and W00.1, and the apps would need a second path dependency.
  - Making the ArgumentParser wrapper a separate package splits the umbrella module.
  - Dropping the group loses Yiddish names for the cli example.
- **The tie is real:** every future dependency of the root package forces a lock change of these three files. This is acceptable for this attempt. Each such change is mechanical, deterministic (resolving twice gives identical bytes) and cheap to review.
- **A better long-term rule, for the user to decide later rather than in D-0055:** treat a fixture's `Package.resolved` as derived from the root package. Two ways to do that:
  1. Generate it, and add a freshness check like W05.8's, instead of locking it by hash.
  2. Stop tracking it and ignore it.

  The root's dependencies are all `exact:`, so a fixture's resolution adds nothing beyond the root's own `Package.resolved`. Either way the lock verifier or the "left the tree unchanged" checks would change, which needs its own decision and review. I recommend D-0055 records this as an open question.

## 5. Did the implementer miss any other file?

No.

- `git ls-files` and `find` under `Spikes/` and `Tests/` show exactly three `Package.resolved` files outside `.build`, the three in this change.
- The only `Package.swift` files with a path dependency on the root are the same three. `Tests/Fixtures/W04/builds/wrapper` has no dependency on the root.
- The three Xcode spikes (`Spikes/xcode-{hello,error,yiddish}`) reference the root as a local package (`relativePath = ../..`, `project.pbxproj:317/319`). However:
  - Their `xcshareddata/swiftpm/` holds no `Package.resolved`; it holds only an empty `configuration` directory.
  - Nothing there is tracked: `*.xcodeproj` is in `.gitignore`, and `git ls-files Spikes` lists no file in it.
  - The lock excludes `.xcodeproj` (`DECISIONS.md:710-719`).
  - So no locked file there can be rewritten. This is the same situation the Yams and swift-syntax pins already created.

## 6. Other observations

- **Process.** The implementer's proof (report §11) put the new files into the workspace's own `Spikes/` and `Tests/` and built there, then restored the originals. They state that the originals are byte-identical again, and I confirmed the w07-impl copies are still `af69df40…`, `c696d6d6…`, `539250bb…`. Future reproductions should use a scratch copy, as this review did.
- **Paperwork still owed.**
  - D-0055 must be written. It should name D-0019 point 1 as the rule being applied and the long-term question from item 4.
  - `Tests/tests.lock:10,13,116` must be re-hashed through the lock procedure, in the same commit that merges the root `Package.swift`/`Package.resolved` change. Without that, W01.4, W01.7, W04.4 and W04.6 fail on the main line (shown in item 1).

## Files reviewed (proposed content, `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w07-impl/lockchange/…`)

```
6baa75ae5fdd6c9ca17369a5610f54b689e4f6db56d3cd97fdb89ac53c15bfd5  Spikes/plugin-hello/Package.resolved
3d2523c9c3e6a56dd179fbd2ad5f74fdcff63dbd8d188b79b2298d9b0c8a3bda  Spikes/plugin-error/Package.resolved
652f2274607cc6e3d2255fad8165c7c28d249088f0c0c5ecc6ff1a54bf6bcff3  Tests/Fixtures/W04/builds/hello-package/Package.resolved
```

VERDICT: AGREE WITH FINDINGS — forced, reproducible byte-for-byte, only the official 1.8.2 pin added; record D-0055 (citing D-0019 pt 1), re-hash tests.lock:10,13,116 in the same commit as the root manifest change, and open the long-term question of locking derived fixture Package.resolved files
