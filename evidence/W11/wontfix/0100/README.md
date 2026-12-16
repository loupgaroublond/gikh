# 0100, what task 0227 leaves: members inside `#Predicate` (task 0229)

Left OPEN until task 0227 lands (the macro's NAME is 0227's: `plib.swift` is what it will emit).

- A method (`localizedStandardContains`, `contains`): `repro.swift` → `compiler.txt`: "error: The לאָקאַליזירט־סטאַנדאַרט־אַנטהאַלט(_:)
  function is not supported in this predicate". `attempts.txt`: the control with Apple's name inside the Yiddish macro compiles
  (the macro is not at fault); `contains` through its wrapper gives the same error.
- A property (`isEmpty`, `persistentModelID`) through its wrapper: it compiles; `run-properties.swift` → `run.txt`: SwiftData stops the process
  ("Invalid KeyPath title.איז־לײדיק on Book points to a value type" / "Couldn't find \Book.בלײַביק־מאָדעל־אי״ד on Book"), where the
  English predicate fetches one row. Each predicate runs in its own child process; in-memory store; `-Onone` and `-O`.
