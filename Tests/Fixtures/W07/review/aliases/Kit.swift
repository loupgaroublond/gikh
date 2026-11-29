public struct ReadConfig: Sendable { public init() {} }
public struct Context<V> where V: Document { public init() {} }
public protocol Document {
    associatedtype Snapshot
    typealias ReadConfiguration = ReadConfig
    typealias Context = Kit.Context<Self>
    typealias Item = Self.Snapshot
    init(configuration: Self.ReadConfiguration)
    func make(context: Self.Context) -> Self.Snapshot
}
