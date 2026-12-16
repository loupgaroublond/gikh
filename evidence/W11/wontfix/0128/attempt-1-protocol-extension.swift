struct S { var a = 1 }
protocol Rooted {}
extension Rooted { subscript<V>(שליסלװעג k: KeyPath<Self, V>) -> V { self[keyPath: k] } }
extension S: Rooted {}
let v = S()[שליסלװעג: \S.a]              // an own type that adopted the protocol: compiles
let w = "abc"[שליסלװעג: \String.count]   // a library type that did not
