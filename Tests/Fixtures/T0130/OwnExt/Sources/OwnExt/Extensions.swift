// Task 0130 fixture: the program's own extension members of framework types.

extension Array {
    func average(of keyPath: KeyPath<Element, Double>) -> Double {
        var total = 0.0
        for element in self { total += element[keyPath: keyPath] }
        return isEmpty ? 0 : total / Double(count)
    }
    var middle: Element? { isEmpty ? nil : self[count / 2] }
    static var blank: [Element] { [] }
    static func pair(_ one: Element, _ two: Element) -> [Element] { [one, two] }
    subscript(wrapping index: Int) -> Element { self[index % count] }
    init(twice element: Element) { self = [element, element] }
}

extension Array where Element == Double {
    func total() -> Double { reduce(0, +) }
    var spread: Double { (self.max() ?? 0) - (self.min() ?? 0) }
}

extension Collection {
    func second() -> Element? { dropFirst().first }
    var isLong: Bool { count > 3 }
}

extension Sequence {
    func tally(of keyPath: KeyPath<Element, Double>) -> Double {
        var total = 0.0
        for element in self { total += element[keyPath: keyPath] }
        return total
    }
}

extension String {
    /// The same base name and label as `String.hasPrefix(_:)`, another parameter type.
    func hasPrefix(_ length: Int) -> Bool { count >= length }
    /// The same name as `Collection.first`, on the concrete type: the compiler prefers it.
    var first: Character? { nil }
}
