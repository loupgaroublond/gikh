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
updated = 2026-11-30T00:19:31Z
evidence = ["evidence/W07/0105-implementation-report.md"]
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
