public protocol V {}
public struct Leaf: V { public init() {} }
public struct Padded<T: V>: V { let t: T }
public struct Framed<T: V>: V { let t: T }
public struct Prio: Sendable { public var raw: Int
    public static var high: Prio { Prio(raw: 2) }
    public static var low: Prio { Prio(raw: 1) } }
extension V {
    public func pad() -> some V { Padded(t: self) }
    public func frame() -> some V { Framed(t: self) }
    public func with(_ f: (Self) -> Void) { f(self) }
    public func task(priority: Prio = .high, label: String = "", _ f: () -> Void) -> Self { f(); return self }
}
public func load(_ name: String, options: Set<Int> = []) -> Int { name.count + options.count }
public func other(_ name: String, options: Set<Int> = []) -> Int { name.count - options.count }
public func log() {}
@available(macOS 14, *) @backDeployed(before: macOS 15)
public func now() -> Int { 1 }
@available(macOS 14, *) @backDeployed(before: macOS 15)
public func then() -> Int { 2 }
extension V { public var boxed: some V { Padded(t: self) } }
