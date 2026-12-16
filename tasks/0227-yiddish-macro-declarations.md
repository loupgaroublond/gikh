+++
id = "0227"
title = "Yiddish macro declarations for State, Observable, Model, Query and Predicate in the library; Mode C keeps their Yiddish names"
status = "done"
waypoint = "W11"
kind = "feature"
priority = 1
owner = ""
depends_on = []
created = 2026-12-16T14:40:00Z
updated = 2026-12-16T14:40:00Z
evidence = ["evidence/W11/0227-impl-report.md", "evidence/W11/0227-review.md", "evidence/W11/0227-selftest-report.md", "evidence/W11/0227-tests-report.md"]
closed_reason = ""
+++

The one removal of W11's first pass (`docs/w11-plan.md` §2.1, §4). The generator writes, into the wrapper module
of the macro's framework, a Yiddish macro declaration for each macro below, with the attached/freestanding roles,
names and conformances copied from the SDK's declaration and the same `#externalMacro(module:type:)`; beside the
existing typealias of the same name (the attribute resolves to the macro, as SwiftUI's `State` does). Dictionary 5
stops writing those names in English; B→C keeps them Yiddish. Experiment S1 (`evidence/W11/spikes/`) shows the
expansions are identical once mangled names are normalised.

| Macro | Yiddish | Rows removed (c/u/ch/d/v) | Fallback task |
|---|---|---|---|
| `State` (SwiftUICore, `SwiftUIMacros.StateMacro`) | `״צושטאַנד` | 0/13/11/12/2 | 0098 |
| `Observable` (`ObservationMacros.ObservableMacro`) | `״באַאָבאַכטבאַר` | 0/1/1/0/1 | 0098 |
| `Model` (`SwiftDataMacros.PersistentModelMacro`) | `״מאָדעל` | 0/0/0/3/0 | 0098 |
| `Query` and `Query(sort:)` (`SwiftDataMacros.QueryMacro`) | `״אָנפֿרעג`, label `סאָרטירן` | 0/0/0/5+3/0 | 0098 |
| `Predicate` (`FoundationMacros.PredicateMacro`) | `״פּרעדיקאַט` | 0/0/0/7/0 | 0100 (name only) |

Not in scope (stay English, closed as wontfix by task 0229): `@main`, `Attribute`, `Relationship`, `Transient` and
their arguments (S3: SwiftData reads member attributes by name), the members inside `#Predicate` (E14).

Tests first, by a separate subagent, committed and locked before the implementation:
- per macro, an expansion-equality fixture (English and Yiddish `-dump-macro-expansions`, normalised as in S1);
- B→C fixtures: `@״צושטאַנד` stays Yiddish with no `fallback` source-map entry; `#״פּרעדיקאַט<…> { … }` keeps its
  name Yiddish and its framework members English (`macro-argument` rows unchanged); `@״אָנפֿרעג(סאָרטירן: …)`
  stays Yiddish only where the library has the matching Yiddish-labelled `Query` initializer (S2);
- C→B round trip and `gikh verify` unchanged on the five apps.

## Acceptance criteria

- W09x.10 passes for all five apps with the W09 table updated; W11.2's counts: macro 73 → 14 (cli 1, swiftui 1,
  charts 1, swiftdata 10, viewer 1), all 214 → 155. No other cell rises.
- W09a.7 to W09e.7 (the apps build in Yiddish) and W09x.11 pass. If W09x.11 sees the macro-made mangled names
  differ, the fix is a normalisation rule with its own tests-first lock change, never a known-differences entry
  (task 0185).
- W07 checks (the generator's determinism and goldens) pass, through a reviewed lock change where goldens move.
- `@State` runs: the GUI apps' W09x.9 queued for the screen; the evidence names the run.
- Dictionary 5 names neither 0098 nor 0100 for these five macros; their remaining entries are unchanged.

## Notes

One review round (D-0164). Library writer: the only W11 task that touches `bibliotek/` or the generator.
