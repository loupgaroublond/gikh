@_exported import Orig
extension V {
    @_transparent public func פּאַד() -> some V { self.pad() }
    @_transparent public func ראַם() -> some V { self.frame() }
    @_transparent public func מיט(_ f: (Self) -> Void) { self.with(f) }
}
