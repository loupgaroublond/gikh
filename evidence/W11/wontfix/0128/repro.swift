// Task 0128: the built-in key-path subscript `subscript(keyPath:)` is a member of every type; a Yiddish label
// for it must be declared on every type, that is on Any.
extension Any {
    subscript<V>(שליסלװעג k: KeyPath<Self, V>) -> V { self[keyPath: k] }
}
