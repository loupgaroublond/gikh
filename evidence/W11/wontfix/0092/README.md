# 0092: protocol requirements (`id`, ...): wontfix

`repro.swift`: "type 'P' does not conform to protocol 'Identifiable'". The `@_implements(Identifiable, ID)` plus `@_implements(Identifiable, id)` route compiles (`attempts.txt` attempt 2; `run.txt`: `אײַדי ran`, `7`) but: English names in Mode C 1 today (`id`), 4 by this route (`_implements` twice, `ID`, `id`); with an opaque `some Hashable` it fails, "error: type 'P' does not conform to protocol 'Identifiable'" (attempt 3; `id` alone, attempt 1, fails too); `_implements` is underscored. See task 0059.
