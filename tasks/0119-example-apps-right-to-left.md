+++
id = "0119"
title = "The example apps lay out right to left"
status = "in_progress"
waypoint = "W09"
kind = "feature"
priority = 0
owner = "rtl-probe (opus)"
depends_on = []
created = 2026-11-30T17:00:00Z
updated = 2026-11-30T17:00:00Z
evidence = ["evidence/W09/mode-a-launches.md"]
closed_reason = ""
+++

The user's decision D-0079. The four windowed apps (swiftui, charts, swiftdata, viewer) show
Yiddish text in a left-to-right window today.

## Acceptance criteria

- A mechanism is found, with screenshots as proof on a machine whose system language is English,
  that mirrors the whole window: sidebar side, toolbar order, lists, disclosure triangles, the
  viewer's AppKit text view and split panes. Candidates: the app's localization (development
  region, `yi.lproj`, `CFBundleLocalizations`, `AppleLanguages`), a defaults key the app registers
  at start, SwiftUI's `layoutDirection` environment on each scene, AppKit's
  `userInterfaceLayoutDirection`.
- The cost of each working mechanism is stated: code in the originals, framework symbols that
  need wrappers and words, project settings (which stay English), behaviour on a system whose
  language is Yiddish or Hebrew.
- The chosen mechanism is applied to the four originals in `.mode-a/`, each rebuilt and
  relaunched, with new launch screenshots and source hashes (W09x.2 evidence).
- Charts: axes, legends and the direction of time on the x-axis are looked at and a
  recommendation made (a mirrored time axis may or may not be wanted).
