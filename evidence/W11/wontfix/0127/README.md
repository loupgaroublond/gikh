# 0127: built-in attributes: wontfix

`repro.swift`: "unknown attribute 'אַנטלױפֿנדיק'". Attributes are compiler syntax, resolved by name from a fixed set; a
typealias of the same name is not consulted (attempt 1: same error). A typealias of the function type does not carry
`@escaping` (attempt 2: "assigning non-escaping parameter 'g' to an '@escaping' closure").
