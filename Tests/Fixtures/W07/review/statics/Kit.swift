open class Gadget {
    public init() {}
    public static var shared: Gadget { Gadget() }
    public static func make(count: Int) -> Gadget { Gadget() }
    open class var zone: Int { 1 }
}
public final class Tool {
    public init() {}
    public static var shared: Tool { Tool() }
    public static func make(count: Int) -> Tool { Tool() }
}
public struct Box {
    public init() {}
    public static var empty: Box { Box() }
    public static func make(count: Int) -> Box { Box() }
}
public enum Side {
    case leading
    public static var standard: Side { .leading }
    public static func make(count: Int) -> Side { .leading }
}
public protocol Shape {}
extension Shape {
    public static var unit: Int { 1 }
    public static func make(count: Int) -> Int { count }
}
