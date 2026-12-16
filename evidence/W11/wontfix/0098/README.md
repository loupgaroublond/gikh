# 0098, what task 0227 leaves: `@main` and SwiftData's member attributes (task 0229)

Left OPEN until task 0227 lands: its four macros are not in these proofs.

- `@main`: `repro.swift` → `compiler.txt`: "error: unknown attribute 'הױפּט'". `attempts.txt`: a type of that name is "cannot be used as
  an attribute"; no macro role can write `@main` on its own attachment point (not tried: nothing to try). The only entry point
  without the attribute is a `main.swift` calling the type (`entry-route/`, `entry.txt`): it compiles and runs, but an async
  `main` is run off the main thread there (`DIFFERENT:` in `entry.txt`; with a `@MainActor` main, or a sync main, it is the same,
  and that is a change of program structure, not a rename).
- `Attribute`, `Relationship`, `Transient`: a Yiddish declaration naming Apple's macro implementation (`lib.swift`) COMPILES under
  the English `@Model`, and SwiftData loses what the attribute says: `expansion.txt` (the model macro's expansion has
  `metadata: nil` where English gives `Schema.Attribute(.unique)`), `run.txt` (in-memory container: two inserts with the same
  unique code give 2 rows, not 1; the cascade rule is lost, a child survives; `@Transient` stores the property). `-Onone` and `-O`.
  `attempts.txt`: `originalName: "Attribute"` does not help; a Yiddish `@Model` as well (task 0227's declaration) does not help;
  a typealias is "class 'Attribute' cannot be used as an attribute". The model macro reads its member attributes by their name.
