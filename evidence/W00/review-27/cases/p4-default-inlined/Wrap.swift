@_exported import Orig
extension Two { @_transparent public var name: String { raw } }
extension Two { @_transparent public var טיטל: String { name } }
@_transparent public func טיטל־פֿון<T: Two>(_ t: T) -> String { t.name }
