// Source of Kit.swiftinterface (W09 held generator fixture, Q9: protocols record their parents).
public protocol Arguments {
    func validate()
}
public protocol Command: Arguments {
    static var configuration: Int { get }
}
public protocol AsyncCommand: Command, Sendable {
    func run() async
}
public protocol Plain: AnyObject {}
public struct Tool: Command {
    public static var configuration: Int { 0 }
    public func validate() {}
}
