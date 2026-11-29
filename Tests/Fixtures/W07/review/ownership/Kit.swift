public struct Box {
    public init() {}
    public init(name: __shared String) {}
    public func put(_ value: __owned Int) {}
    public func take(_ value: borrowing Int) {}
    public func give(_ value: consuming Int) {}
    public func other(_ value: Int) {}
}
