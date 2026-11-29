public struct Box {
    var storage = 0
    public init() {}
    public init(value: Int = 0) { storage = value }
    public init(_ text: String, label: String = "") { storage = text.count + label.count }
    @available(macOS 10.15, *)
    @discardableResult
    public func count(of item: Int) -> Int { storage + item }
    @_disfavoredOverload
    public func make(value: Int) -> Int { value }
    public var value: Int { get { storage } set { storage = newValue } }
    public var size: Int { storage }
    public subscript(slot i: Int) -> Int { get { storage + i } set { storage = newValue - i } }
    public static func make(item: Int) -> Box { Box(value: item) }
}
public enum Side { case leading, custom(Int) }
public func log(value: Int) {}
