// Source of the fixture module Kit of task 0146 (Kit.swiftinterface beside it is swiftc 6.4.2's output for this
// file: see evidence/W09/0146-diagnosis-report.md for the command). Originals that are emitted into the client
// (no symbol in the library) and return an opaque type, as SwiftUI's `View.tag(_:includeOptional:)` does.

public protocol Shape {
    func describe() -> Swift.String
}

extension Swift.Int: Shape {
    public func describe() -> Swift.String { "Int \(self)" }
}

public struct Marked<Base: Shape>: Shape {
    public var base: Base
    public var mark: Swift.Int
    public init(base: Base, mark: Swift.Int) {
        self.base = base
        self.mark = mark
    }
    public func describe() -> Swift.String { "\(base.describe()) marked \(mark)" }
}

extension Shape {
    // Client-emitted, opaque result, one underlying type per availability branch (the kind of task 0146).
    @_alwaysEmitIntoClient public func mark(_ value: Swift.Int) -> some Shape {
        if #available(macOS 26.4, *) {
            return Marked(base: self, mark: value)
        } else {
            return Marked(base: Marked(base: self, mark: value), mark: 0)
        }
    }

    // The same with the attribute SwiftUI's interface uses.
    @export(implementation) public func tag(_ value: Swift.Int, twice: Swift.Bool = false) -> some Shape {
        if #available(macOS 26.4, *) {
            return Marked(base: self, mark: twice ? value * 2 : value)
        }
        return Marked(base: Marked(base: self, mark: value), mark: 0)
    }

    // (A client-emitted property with such a type cannot be used at all with Swift 6.4.2: a direct English
    // read of it does not link either, so there is nothing to wrap. See the report.)

    // Controls. Client-emitted, opaque result, a single underlying type.
    @_alwaysEmitIntoClient public func plain(_ value: Swift.Int) -> some Shape {
        Marked(base: self, mark: value)
    }

    // Exported (a symbol in the library), opaque result.
    public func exported(_ value: Swift.Int) -> some Shape {
        Marked(base: self, mark: value)
    }

    // Client-emitted with an availability condition, no opaque result.
    @_alwaysEmitIntoClient public func count() -> Swift.Int {
        if #available(macOS 26.4, *) {
            return 1
        } else {
            return 2
        }
    }
}
