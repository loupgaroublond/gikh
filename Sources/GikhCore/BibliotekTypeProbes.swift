// Task 0106, D-0074 item 5: the type of a declaration from a Clang-synthesized interface is the
// compiler's, not the synthesizer's text. `swift-synthesize-interface` prints C `CGFloat` as
// `Swift.Double` in the CoreFoundation and Foundation syntheses, where a real C `double` prints the
// same, so the text cannot tell them apart. The generator (pure) lists a probe per wrapped
// declaration of a Clang synthesis whose type text has `Swift.Double`; `gikh bridge` type-checks
// the probes and passes the corrections back; the manifest records them (BG §9.1, §18).

/// A wrapped declaration of a Clang synthesis whose `Swift.Double` occurrences are, in fact,
/// `CoreFoundation.CGFloat` (D-0074 item 5). Recorded in the manifest's `typeCorrections`.
public struct BibliotekTypeCorrection: Hashable, Sendable {
    /// The interface label (`clang:Foundation`).
    public var input: String
    public var namespace: Namespace
    public var kind: DeclarationKind
    public var english: Signature
    /// The declaration's type text as synthesized (``BibliotekTypeProbe/type``).
    public var type: String
    /// The 0-based indices of the `Swift.Double` occurrences in `type` that are
    /// `CoreFoundation.CGFloat`, ascending, never empty.
    public var cgfloat: [Int]

    public init(input: String, namespace: Namespace, kind: DeclarationKind, english: Signature, type: String, cgfloat: [Int]) {
        self.input = input
        self.namespace = namespace
        self.kind = kind
        self.english = english
        self.type = type
        self.cgfloat = cgfloat
    }
}

/// One declaration to type-check (D-0074 item 5).
public struct BibliotekTypeProbe: Hashable, Sendable {
    public var input: String
    public var namespace: Namespace
    public var kind: DeclarationKind
    public var english: Signature
    /// The type texts in order (each parameter's, then the result or the property's type), written
    /// `(P1, P2) -> R` for a function, initializer or subscript (`-> Self` for an initializer) and
    /// as the property's type for a property.
    public var type: String
    /// How many `Swift.Double` occurrences `type` has.
    public var occurrences: Int
    /// The modules a probe file imports.
    public var imports: [String]

    // The text pieces of the probe.
    var parameterTypes: [String]
    var resultType: String?
    var owner: String?
    var form: Form

    enum Form: Hashable, Sendable {
        case instanceProperty, staticProperty, topLevelProperty
        case instanceFunction(effects: String), staticFunction(effects: String), topLevelFunction(effects: String)
        case initializer(effects: String, failable: String)
        /// No probe can name it (generic, mutating, subscript, …): reported, never corrected.
        case notFormable(String)
    }

    /// Why no probe can be formed, or nil.
    public var notFormable: String? {
        if case .notFormable(let why) = form { return why }
        return nil
    }

    /// Every assignment to try: the sets of occurrence indices written `CoreFoundation.CGFloat`,
    /// the empty set (the text as synthesized) first, then by size and lexicographically.
    public var assignments: [[Int]] {
        var result: [[Int]] = []
        for size in 0...occurrences {
            func choose(_ start: Int, _ chosen: [Int]) {
                if chosen.count == size { result.append(chosen); return }
                guard start < occurrences else { return }
                for i in start..<occurrences { choose(i + 1, chosen + [i]) }
            }
            choose(0, [])
        }
        return result
    }

    /// One line of Swift declaring a function named `name` that type-checks exactly when the
    /// declaration's type, with the occurrences in `cgfloat` written `CoreFoundation.CGFloat`,
    /// is the compiler's. Nil when ``notFormable`` is set.
    public func line(name: String, cgfloat: [Int]) -> String? {
        var counter = 0
        let chosen = Set(cgfloat)
        func fix(_ text: String) -> String {
            BibliotekTypeProbes.replacingDoubles(in: text) { defer { counter += 1 }; return chosen.contains(counter) }
        }
        let parameters = parameterTypes.map(fix)
        let result = resultType.map(fix)
        let member = "`" + english.baseName + "`"
        let reference = member + "(" + (english.argumentLabels ?? []).map { $0 + ":" }.joined() + ")"
        let list = "(" + parameters.joined(separator: ", ") + ")"
        switch form {
        case .instanceProperty:
            return "func \(name)(_ v: \(owner!)) { let _: (\(result!)).Type = type(of: v.\(member)) }"
        case .staticProperty:
            return "func \(name)() { let _: (\(result!)).Type = type(of: \(owner!).\(member)) }"
        case .topLevelProperty:
            return "func \(name)() { let _: (\(result!)).Type = type(of: \(owner!)\(member)) }"
        case .instanceFunction(let effects):
            return "func \(name)() { let _: (\(owner!)) -> \(list) \(effects)-> \(result!) = \(owner!).\(reference) }"
        case .staticFunction(let effects):
            return "func \(name)() { let _: \(list) \(effects)-> \(result!) = \(owner!).\(reference) }"
        case .topLevelFunction(let effects):
            return "func \(name)() { let _: \(list) \(effects)-> \(result!) = \(owner!)\(reference) }"
        case .initializer(let effects, let failable):
            let labels = (english.argumentLabels ?? []).map { $0 + ":" }.joined()
            return "func \(name)() { let _: \(list) \(effects)-> \(owner!)\(failable) = \(owner!).init(\(labels)) }"
        case .notFormable:
            return nil
        }
    }

    /// The correction the probes give: nil when the text as synthesized type-checks; the one
    /// other assignment that type-checks; else an error text (none or several do).
    public func correction(compiling: [[Int]]) -> Result<BibliotekTypeCorrection?, BibliotekTypeProbeFailure> {
        if compiling.contains([]) { return .success(nil) }
        guard compiling.count == 1, let only = compiling.first else {
            return .failure(BibliotekTypeProbeFailure(
                message: "\(input) \(namespace.path) \(english.text): \(type): "
                    + (compiling.isEmpty ? "no assignment of CGFloat type-checks" : "\(compiling.count) assignments type-check")))
        }
        return .success(BibliotekTypeCorrection(
            input: input, namespace: namespace, kind: kind, english: english, type: type, cgfloat: only))
    }
}

/// Why the probes give no correction.
public struct BibliotekTypeProbeFailure: Error, Hashable, Sendable {
    public var message: String
}

enum BibliotekTypeProbes {

    static let double = "Swift.Double"
    static let cgfloat = "CoreFoundation.CGFloat"

    /// `text` with each `Swift.Double` (not part of a longer name) replaced by
    /// `CoreFoundation.CGFloat` when `replace()` (called once per occurrence, in order) says so.
    static func replacingDoubles(in text: String, _ replace: () -> Bool) -> String {
        var result = ""
        var rest = Substring(text)
        while let range = rest.range(of: double) {
            let before = range.lowerBound == rest.startIndex ? nil : rest[rest.index(before: range.lowerBound)]
            let after = range.upperBound == rest.endIndex ? nil : rest[range.upperBound]
            let standsAlone = !(before.map(isNamePart) ?? false) && before != "." && !(after.map(isNamePart) ?? false)
            result += rest[..<range.lowerBound]
            if standsAlone, replace() { result += cgfloat } else { result += rest[range] }
            rest = rest[range.upperBound...]
        }
        return result + rest
    }

    static func isNamePart(_ c: Character) -> Bool { c.isLetter || c.isNumber || c == "_" }

    static func count(_ text: String) -> Int {
        var n = 0
        _ = replacingDoubles(in: text) { n += 1; return false }
        return n
    }

    /// The probe of one emitted declaration, or nil when it is not from a Clang synthesis or its
    /// type text has no `Swift.Double`.
    static func probe(_ d: ReadDeclaration, input: String, types: [String: ReadType]) -> BibliotekTypeProbe? {
        guard input.hasPrefix("clang:") else { return nil }
        let kind = d.declaration.kind
        var parameterTypes: [String] = []
        var resultType: String?
        switch kind {
        case .variable:
            resultType = d.propertyType
        case .function, .subscript:
            parameterTypes = d.parameters.map(\.type)
            resultType = d.result ?? "Swift.Void"
        case .initializer:
            parameterTypes = d.parameters.map(\.type)
        case .type, .enumCase:
            return nil
        }
        let texts = parameterTypes + [resultType].compactMap { $0 }
        let occurrences = texts.map(count).reduce(0, +)
        guard occurrences > 0 else { return nil }
        let type = kind == .variable
            ? resultType ?? ""
            : "(" + parameterTypes.joined(separator: ", ") + ") -> " + (resultType ?? "Self")
        let topLevel = d.typePath.isEmpty
        let owner = topLevel ? d.declaringModule + "::" : d.declaringModule + "::" + d.typePath.joined(separator: ".")
        let effects = (d.isAsync ? "async " : "") + (d.isThrowing ? "throws " : "")
        var form: BibliotekTypeProbe.Form
        let ownerIsGeneric = !topLevel && d.typePath.indices.contains {
            !(types[BibliotekGenerating.typeKey(d.declaringModule, Array(d.typePath[...$0]))]?.genericParameters.isEmpty ?? true)
        }
        if d.genericClause != nil || d.whereClause != nil || d.extensionWhere != nil || ownerIsGeneric {
            form = .notFormable("generic")
        } else if texts.contains(where: { $0.contains("Self") || $0.contains("some ") }) {
            form = .notFormable("Self or an opaque type in its type")
        } else if !(d.declaration.english.baseName.first.map { $0.isLetter || $0 == "_" } ?? false) && kind != .initializer {
            form = .notFormable("an operator")
        } else {
            switch kind {
            case .variable:
                if d.getterIsAsync || d.getterThrows {
                    form = .notFormable("an effectful getter")
                } else {
                    form = topLevel ? .topLevelProperty : d.isStatic ? .staticProperty : .instanceProperty
                }
            case .function:
                if d.modifiers.contains("mutating") {
                    form = .notFormable("mutating")
                } else {
                    form = topLevel ? .topLevelFunction(effects: effects)
                        : d.isStatic ? .staticFunction(effects: effects) : .instanceFunction(effects: effects)
                }
            case .initializer:
                form = .initializer(effects: effects, failable: d.failable ?? "")
            default:
                form = .notFormable("a subscript")
            }
        }
        var imports = [d.declaringModule]
        let interfaceModule = String(input.dropFirst("clang:".count))
        if interfaceModule != d.declaringModule { imports.append(interfaceModule) }
        return BibliotekTypeProbe(
            input: input, namespace: d.declaration.namespace, kind: kind, english: d.declaration.english, type: type,
            occurrences: occurrences, imports: imports, parameterTypes: parameterTypes, resultType: resultType,
            owner: owner, form: form)
    }

    /// Applies `corrections` to an emitted declaration; returns the one applied, if any.
    static func apply(_ corrections: [BibliotekTypeCorrection], to d: inout ReadDeclaration, input: String)
        -> BibliotekTypeCorrection?
    {
        guard input.hasPrefix("clang:"), let probe = probe(d, input: input, types: [:]),
            let correction = corrections.first(where: {
                $0.input == input && $0.namespace == probe.namespace && $0.kind == probe.kind
                    && BibliotekRules.sameScalars($0.english.text, probe.english.text)
                    && BibliotekRules.sameScalars($0.type, probe.type)
            })
        else { return nil }
        var counter = 0
        let chosen = Set(correction.cgfloat)
        func fix(_ text: String) -> String {
            replacingDoubles(in: text) { defer { counter += 1 }; return chosen.contains(counter) }
        }
        switch d.declaration.kind {
        case .variable:
            d.propertyType = d.propertyType.map(fix)
        case .function, .subscript, .initializer:
            for i in d.parameters.indices { d.parameters[i].type = fix(d.parameters[i].type) }
            if d.declaration.kind != .initializer { d.result = d.result.map(fix) }
        case .type, .enumCase:
            return nil
        }
        return correction
    }
}
