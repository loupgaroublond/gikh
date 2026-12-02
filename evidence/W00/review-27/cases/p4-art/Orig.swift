public protocol Named { var name: String { get } }
extension Named { public var name: String { "default" } }
public protocol Ident { associatedtype ID; var id: ID { get } }
public protocol Two { var name: String { get }; var raw: String { get } }
