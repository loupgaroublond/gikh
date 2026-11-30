+++
id = "0107"
title = "Fallback: a framework symbol that is itself a disfavored overload has no Yiddish form"
status = "open"
waypoint = "W09"
kind = "fallback"
priority = 1
owner = ""
depends_on = ["0105"]
created = 2026-11-30T00:19:31Z
updated = 2026-11-30T04:01:24Z
evidence = ["evidence/W07/0105-implementation-report.md", "evidence/W07/review-3.md"]
closed_reason = ""
+++

From the fix of task 0105 (`evidence/W07/0105-implementation-report.md` §6 item 1); rule in D-0060
(tentative). D-0057 leaves an original unwrapped when it is itself `@_disfavoredOverload`, because a wrapper
of it cannot be ranked below it. SwiftUI marks most of its `String`-title overloads so:
`Label(title, systemImage:)`, `Button(title, systemImage:)`, `Toggle(title, isOn:)`, `navigationTitle(title)`
called with a `String` variable have no Yiddish call. 84 symbols; 19 compile errors in the five example apps.

## Acceptance criteria

- A recorded decision by the user among: such originals wrapped under their own Yiddish base name; B→C
  writing such a call in English (it needs the argument's type, so the compiler's index); or the apps
  written so that they do not need these overloads.
- The five example apps have no compile error from this cause.

Updated after D-0061 and the third W07 review (H3): 62 of the 84 are wrapped again. What remains are the 22
overloads that are disfavored AND reachable without a Yiddish label: `Button` (2), `LabeledContent` (2),
`Section` (5), `WindowGroup` (3), `ForEach` (5), `Group` (5). Their unlabelled Yiddish form works without a
wrapper; only the labelled form (`״קנעפּל(t, פּעולה: { })`) has none. They are recorded nowhere yet: the
manifest must list them (D-0065). The example apps no longer show a compile error from this cause.
