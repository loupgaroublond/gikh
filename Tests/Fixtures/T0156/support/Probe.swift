// Compiled beside the English programs and beside their Mode C (never converted): what a program
// can observe about a key path besides applying it. A key path of a stored property has an
// offset; a key path of a wrapper's computed property has none.
func zzProbe<Root, Value>(_ keyPath: KeyPath<Root, Value>) -> String {
    MemoryLayout<Root>.offset(of: keyPath).map { "stored at \($0)" } ?? "computed"
}
