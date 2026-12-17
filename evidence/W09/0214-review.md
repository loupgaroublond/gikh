# Task 0214: independent review (SwiftData model names in Mode C, the forwarder rule)

Reviewer: rev-0214 (claude-opus-5-5), one round (D-0164). Workspace `.worktrees/t0227`, on top of the
implementer's last change `wztwnozv`. The reviewer wrote none of the reviewed code.

## 0. Read

D-0179 (item 6), D-0183, D-0164, D-0180; `evidence/W09/0214-impl-report.md`, `0214-tests-report.md`,
`0178/diagnosis.md`, `0214-headless-proof/`, `0214-proposed-lock-change/` (README, four patches and the
PROGRESS table patch); `jj diff --from attempt-003 --to wztwnozv Sources docs`, the whole of
`Sources/GikhCore/ModeCModels.swift`; the swiftdata example's regenerated Mode C (`Models` and every file
that uses a model).

First reading of the code (to be confirmed by the runs below):

- The swiftdata example's Mode C is as D-0179 item 6 says: three classes with English names and aliases,
  13 persisted properties with forwarders, `@Transient` left alone, the initializers assign `self.<ASCII>`,
  every `#Predicate` member and every key path given to `@Query` / `SortDescriptor` / `@Relationship` is ASCII.
- Suspected: a key path or predicate whose root is a NON-model type falls back to "the one ASCII name every
  model gives that Yiddish name" (`Table.ascii(_:of: nil)` is called with `known == false` also when the root
  is a known non-model type), so a non-model property with the same Yiddish name as a model property would be
  renamed. To be tested.
- Suspected: D-0183 point 10 (a `let`, several bindings, no type annotation) is skipped silently; what the
  store then does is to be tested.

(Sections 1 to 5 follow, with the runs.)
