+++
id = "0226"
title = "Key paths that name a wrapper: decide the root from the index store of a first Mode C build"
status = "open"
waypoint = "W09"
kind = "feature"
priority = 3
owner = ""
depends_on = ["0169"]
created = 2026-12-16T00:00:00Z
updated = 2026-12-16T00:00:00Z
evidence = []
closed_reason = ""
+++

Task 0169 showed that B→C cannot decide from the text whether a root-less key-path component such as
`/.צאָל` names the program's own member or a wrapper's property, when the program declares a member of
that name (charts `WeatherStore:74`, cli `TextStatistics:44`). It needs the root type, which only a type
checker knows (`docs/b-to-c.md` §4.17a). Today such components are reported (`gikh to-hybrid
--key-path-report`), and the charts line is listed under KEYPATH-AS-FUNCTION (D-entry of task 0169).

The compiler can decide it. In the index store of a Mode C build, the occurrence of the component refers
either to the own declaration or to the wrapper (`(extension in ביבליאָטעק):Swift.Array.צאָל`). A second
pass could write the original's English name exactly where the occurrence is a wrapper's property whose
original is known (manifest), as a `key-path` fallback. Design questions to settle first: where the pass
runs (not inside the SwiftPM build-tool plugin, which runs before compilation; perhaps `gikh compile` and
the app builds only), what a build without an index store does, and how C→B keeps the round trip.

## Acceptance criteria

- A design note in `docs/b-to-c.md` and a decision; then tests first.
- charts `WeatherStore:74` and cli `TextStatistics:44` reach `Array.count` / `Collection.count` through the
  library's key path in Mode C. The KEYPATH-AS-FUNCTION entry of `known-differences/charts.txt` becomes
  stale and is removed (lock change).
- The `--key-path-report` of the five apps lists only components that name own members.

## Notes

Not started. Filed by task 0169 on the orchestrator's ruling.

2026-12-16: out of scope for the first release by the user's ruling (D-0187); stays open, listed among the release's known issues.
