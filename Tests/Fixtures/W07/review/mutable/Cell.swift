public struct Cell {
    var storage = 0
    public init() {}
    public var changed: Int { get { storage } yielding mutate { yield &storage } }
}
