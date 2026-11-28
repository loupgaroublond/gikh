// W07 skeleton: the SDK diff (W07.7).
// Specification: docs/bibliotek-generator.md (cited as BG §13).

/// A symbol as the diff counts it: one (namespace, kind, English signature), whatever the number
/// of overloads (BG §13.1).
public struct InterfaceSymbol: Hashable, Sendable, Comparable, CustomStringConvertible {
    public var namespace: Namespace
    public var kind: DeclarationKind
    public var english: Signature

    public init(namespace: Namespace, kind: DeclarationKind, english: Signature) {
        self.namespace = namespace
        self.kind = kind
        self.english = english
    }

    /// Ordered by namespace path, then signature text, then kind raw value, each compared by
    /// Unicode scalar values.
    public static func < (lhs: InterfaceSymbol, rhs: InterfaceSymbol) -> Bool {
        fatalError("unimplemented: W07")
    }

    /// `<namespace> <kind> <signature>`, for example `Kit.Box func map(_:)`.
    public var description: String {
        fatalError("unimplemented: W07")
    }
}

/// The result of comparing two versions of the same interfaces.
public struct InterfaceDiffResult: Hashable, Sendable {
    /// Symbols in the new interfaces and not in the old, sorted.
    public var added: [InterfaceSymbol]
    /// Symbols in the old interfaces and not in the new, sorted.
    public var removed: [InterfaceSymbol]

    public init(added: [InterfaceSymbol], removed: [InterfaceSymbol]) {
        self.added = added
        self.removed = removed
    }

    /// One line per symbol, `+ <symbol>` for every added one then `- <symbol>` for every
    /// removed one, each line ending in `\n`; the empty string when both lists are empty.
    public var text: String {
        fatalError("unimplemented: W07")
    }
}

/// The SDK diff (BG §13).
public enum InterfaceDiff {
    /// The symbols of the interfaces: every ``InterfaceReader`` declaration whose `skip` is not
    /// `.deprecated` or `.unavailable`, reduced to ``InterfaceSymbol``.
    public static func symbols(in interfaces: [InterfaceText], config: BibliotekConfig) throws(BibliotekError)
        -> Set<InterfaceSymbol>
    {
        fatalError("unimplemented: W07")
    }

    /// Compares `old` with `new` (each one or more interfaces of the same modules).
    public static func diff(old: [InterfaceText], new: [InterfaceText], config: BibliotekConfig)
        throws(BibliotekError) -> InterfaceDiffResult
    {
        fatalError("unimplemented: W07")
    }
}
