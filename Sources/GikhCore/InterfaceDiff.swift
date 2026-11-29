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
        if !BibliotekRules.sameScalars(lhs.namespace.path, rhs.namespace.path) {
            return BibliotekRules.scalarLess(lhs.namespace.path, rhs.namespace.path)
        }
        if !BibliotekRules.sameScalars(lhs.english.text, rhs.english.text) {
            return BibliotekRules.scalarLess(lhs.english.text, rhs.english.text)
        }
        return BibliotekRules.scalarLess(lhs.kind.rawValue, rhs.kind.rawValue)
    }

    /// `<namespace> <kind> <signature>`, for example `Kit.Box func map(_:)`.
    public var description: String {
        "\(namespace.path) \(kind.rawValue) \(english.text)"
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
        added.map { "+ \($0)\n" }.joined() + removed.map { "- \($0)\n" }.joined()
    }
}

/// The SDK diff (BG §13).
public enum InterfaceDiff {
    /// The symbols of the interfaces: every ``InterfaceReader`` declaration whose `skip` is not
    /// `.deprecated` or `.unavailable`, reduced to ``InterfaceSymbol``.
    public static func symbols(in interfaces: [InterfaceText], config: BibliotekConfig) throws(BibliotekError)
        -> Set<InterfaceSymbol>
    {
        var result: Set<InterfaceSymbol> = []
        for interface in interfaces {
            for d in try InterfaceReader.declarations(in: interface, config: config)
            where d.skip != .deprecated && d.skip != .unavailable {
                result.insert(InterfaceSymbol(namespace: d.namespace, kind: d.kind, english: d.english))
            }
        }
        return result
    }

    /// Compares `old` with `new` (each one or more interfaces of the same modules).
    public static func diff(old: [InterfaceText], new: [InterfaceText], config: BibliotekConfig)
        throws(BibliotekError) -> InterfaceDiffResult
    {
        let before = try symbols(in: old, config: config)
        let after = try symbols(in: new, config: config)
        return InterfaceDiffResult(added: after.subtracting(before).sorted(), removed: before.subtracting(after).sorted())
    }
}
