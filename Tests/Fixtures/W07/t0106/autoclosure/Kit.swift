public struct Table {
    // H2: the last parameter is an autoclosure, which takes no trailing closure; the Yiddish label must be
    // written: not reachable without a Yiddish label, no attribute (Dictionary.subscript(_:default:)).
    public subscript(key: Int, default value: @autoclosure () -> Int) -> Int { value() }
    // The same with an ordinary closure last: reachable as `t[1] { 0 }`: with the attribute.
    public subscript(key: Int, fallback value: () -> Int) -> Int { value() }
    // An initializer whose only parameter is an autoclosure: no attribute.
    public init(value: @autoclosure () -> Int) {}
    // An escaping autoclosure last, after an unlabelled parameter: no attribute.
    public init(_ a: Int, make: @autoclosure @escaping () -> Int) {}
    // An autoclosure with a default: reachable by the default (`Table(1)`): with the attribute.
    public init(_ a: Int, _ b: Int, fallback: @autoclosure () -> Int = 0) {}
    // An ordinary closure last: reachable as `Table { 0 }`: with the attribute.
    public init(content: () -> Int) {}
}
