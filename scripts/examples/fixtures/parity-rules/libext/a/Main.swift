// Mode A (review of task 0169): an own `count` and a key path VALUE to the standard library's `Collection.count`.
struct W { let count: Int }
func f() -> String { let k = \Substring.count; return "\(k)" }
