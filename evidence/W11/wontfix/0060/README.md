# 0060: App.body: wontfix

`repro.swift`: "type 'ו' does not conform to protocol 'App'". The `@_implements(אַפּ, Body)` plus `@_implements(אַפּ, body)` route compiles with a written body type (`attempts.txt` attempt 1) but: English names in Mode C 1 today, 4 by this route (`_implements` twice, `Body`, `body`); with `some Scene` it fails, "error: type 'ו' does not conform to protocol 'App'" (attempt 2); `_implements` is underscored. See task 0059.
