# Sources of docs/known-issues.md

Each item of section 2, where it comes from, and how it was found to be still true of the tree at
`attempt-003` (by reading only; nothing was built or run).

| Item | From | Still true because |
|---|---|---|
| custom `main`, `CodingKeys`, ArgumentParser option names | task 0214 (open), D-0163 item 4, docs/install.md §7 | task 0214's note says only the `@Model` part merged; `grep CodingKeys Sources/` finds nothing |
| reconversion undoes English names | docs/install.md §7 | a property of the converter, unchanged by any later decision |
| "0 names stay English" with an unwrapped name | task 0220 (open) | open task, no later decision |
| `type(of:)`, `TaskPriority.background` | task 0161; D-0187 item 4 | D-0187 keeps it open |
| own names from lexicon words | docs/install.md §7 | unchanged |
| bare calls, base names with lexicon words, `self.init` | tasks 0207, 0161; D-0159 item 2; D-0187 item 4; docs/b-to-c.md §4.18 limits 2, 3 | D-0187 keeps 0207 open; b-to-c limits match |
| labels restored only without unknown imports | D-0161 items 1, 2; D-0163 item 5; docs/b-to-c.md §4.18 | D-0163 item 5 says the rule applies only in a target without unknown import |
| own member vs library member | D-0159 item 1; b-to-c §4.18 limit 1 | documented limit |
| another module's member on a library type | task 0174 (open); D-0139 limit (2); b-to-c §4.17 limit 2 | open task; b-to-c states the same for the twin |
| key paths naming a library property | task 0226; D-0187 item 6; b-to-c §4.17a | D-0187 keeps it open; `--key-path-report` documented in b-to-c |
| own variadic parameter initializer | D-0139 item 3; D-0188 item 1; b-to-c twin section | decision and doc agree |
| call forms not attributed to a type | D-0139 documented limits (1), (2); b-to-c | pinned by `limit_` tests per b-to-c |
| twin in Mode C | D-0139 item 1; D-0188 | implemented (task 0183, review APPROVE) |
| SwiftData ASCII names, alias, forwarders | D-0179 item 6; D-0183; QUESTIONS L1; b-to-c §4.19 | L1 "ships as it is" (D-0191 item 3) |
| store does not read across builds for enum values | QUESTIONS L1 update; `evidence/W09/0214-review.md` §4 runs | L1 unchanged |
| un-annotated persisted `var` stops the build | 0214 review F1; `Sources/GikhCore/ModeCModels.swift:428` | message text found in source |
| `#if`, `let`, several bindings, nested qualified model | D-0183 item 10; 0214 review F2, FU-2; task 0214 note "review's follow-ups open" | follow-ups not yet fixed per the task note |
| no Yiddish `#Index`/`#Unique` | 0214 review FU-3 | library macros are the five of b-to-c §4.11 |
| macro messages in English | 0227 review F4 | follow-up F4, no fix recorded |
| `@Attribute` etc. English in Mode C | b-to-c §4.11 (task 0227), tasks 0098, 0100 | documented there |
| regex literals `#/…/#` | D-0147 item 1; task 0191; docs/a-to-b.md §3 item 2 | backlog task open |
| English `.swift` mixed with `.gikh` | task 0216; `evidence/W09/0213-review.md` F1 | open task |
| `gikh compile` from Homebrew | docs/install.md §6 | unchanged |
| `--lexicon` only in `to-yiddish` | task 0209 (open); docs/a-to-b.md §8 | open task |
| `scan`/`audit` refusals | task 0143 (open) | open task |
| no version check | docs/install.md top; docs/release.md §1.4 | unchanged |
| slow first build | docs/release.md §1.2; docs/install.md §6 | unchanged |
| autoclosure | task 0131; D-0187 item 1 | D-0187 |
| CGPoint/CGFloat | tasks 0221, 0181; D-0187 item 2 | D-0187 |
| ligature + digraph | task 0198; D-0187 item 3 | D-0187 |
| statics through concrete type | task 0219; D-0187 item 5 | D-0187 |
| `Double(n)` in `Date` extension | task 0179 (open) | open task |
| Not in this release | D-0150 item 4; D-0191; docs/release.md §1.5, C2, C4 | decisions |
| Left out on purpose | `print` (QUESTIONS K1): the user writes `דרוקן`, the report row is internal; viewer and example-app tasks (0082, 0223, 0224, 0233, 0234); tests/checks tasks | not met by an ordinary program |
