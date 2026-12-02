@_exported import Orig
extension V {
    public var קעסטל: some V { @_transparent get { self.boxed } }
    @_transparent public func מיט(_ f: (Self) -> Void) { self.with(f) }
}
