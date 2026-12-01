struct Holder {
    var name: String
    subscript<T>(keyPath kp: KeyPath<Holder, T>) -> String { "own" }
}
