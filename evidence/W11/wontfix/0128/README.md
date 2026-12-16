# 0128: the `keyPath:` subscript label: wontfix

`repro.swift`: "non-nominal type 'Any' cannot be extended". The built-in subscript belongs to every type. Attempt: a
protocol extension compiles, but serves only types that adopt the protocol: an own type yes, `"abc"[שליסלװעג: \String.count]`
"extraneous argument label". A library type would need its own extension, one per type, for every type a program can name.
