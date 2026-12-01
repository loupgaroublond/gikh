extension Dictionary {
    func keyCount() -> Int { keys.count }
    var isSingle: Bool { count == 1 }
    static var none: [Key: Value] { [:] }
    subscript(orZero key: Key) -> Int { self[key] == nil ? 0 : 1 }
    init(single key: Key, _ value: Value) { self = [key: value] }
}

func useSameFile(table: [String: Int]) -> Int {
    let single = Dictionary(single: "a", 1)
    let none = [String: Int].none
    let frameworkValues = table.values
    let frameworkMerged = table.merging(single) { one, _ in one }
    _ = (none, frameworkValues, frameworkMerged, table.isSingle)
    return table.keyCount() + table[orZero: "a"]
}
