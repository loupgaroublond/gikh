// Overload families (D-0084, task 0110) and the overloads of wrapped symbols that get no wrapper
// (the recording half of task 0107). Specification: docs/bibliotek-generator.md §7.1a.

/// Why one overload has no wrapper while an overload of the same base name on the same type has one.
public enum OverloadGap: String, Hashable, Sendable, CaseIterable {
    /// A word of its name is missing / ambiguous / another keyword's word.
    case missingWords = "missing-words"
    case ambiguousWords = "ambiguous-words"
    case keywordWord = "keyword-word"
    /// D-0061: the original is `@_disfavoredOverload` and an English call could reach its wrapper (the 22).
    case disfavoredOriginal = "disfavored-original"
    case variadic
    case unsupportedFeature = "unsupported-feature"
    case deprecated
}

/// One overload without a wrapper whose signature has a wrapped overload (task 0107; the 22 of D-0061).
public struct UnwrappedOverload: Hashable, Sendable {
    public var namespace: Namespace
    public var english: Signature
    public var gap: OverloadGap
    /// The label of the interface it was read from (as in ``BibliotekManifest/inputs``) and its 1-based line.
    public var interface: String
    public var line: Int

    public init(namespace: Namespace, english: Signature, gap: OverloadGap, interface: String, line: Int) {
        self.namespace = namespace
        self.english = english
        self.gap = gap
        self.interface = interface
        self.line = line
    }
}

/// One overload a call could confuse with a wrapped one and that has no wrapper (D-0065).
public struct FamilyGap: Hashable, Sendable {
    public var namespace: Namespace
    public var english: Signature
    public var gap: OverloadGap
    /// For the word gaps: the missing or ambiguous lookup keys. Empty otherwise.
    public var words: [String]
    /// The English signatures of the overloads it shares a call shape with: the wrapped ones for a gap of
    /// its own (R3); the selected or added ones for a word gap (R2). Sorted by scalars, unique.
    public var siblings: [Signature]
    /// One call shape they share, written as a call (`overlay(_:)`, `init(_:content:)`, `toolbar {}`), the
    /// first in scalar order.
    public var shape: String
    public var interface: String
    public var line: Int

    public init(
        namespace: Namespace, english: Signature, gap: OverloadGap, words: [String], siblings: [Signature], shape: String,
        interface: String, line: Int
    ) {
        self.namespace = namespace
        self.english = english
        self.gap = gap
        self.words = words
        self.siblings = siblings
        self.shape = shape
        self.interface = interface
        self.line = line
    }
}

enum BibliotekFamilies {

    /// The call shapes a declaration accepts: which labels a call writes in parentheses, in order, and how
    /// many trailing closures (the first unlabelled, the others with their labels). A defaulted or variadic
    /// parameter may be left out; a suffix of the written parameters whose types are functions may be
    /// trailing closures (not for subscripts). Properties and payload-less cases have the one shape `.`.
    static func shapes(_ d: ReadDeclaration) -> Set<String> { Set(shapeParameters(d).keys) }

    /// Each call shape with the parameters a call of that shape writes, in order.
    static func shapeParameters(_ d: ReadDeclaration) -> [String: [ReadParameter]] {
        switch d.declaration.kind {
        case .variable, .type: return [".": []]
        case .enumCase where d.declaration.english.argumentLabels == nil: return [".": []]
        default: break
        }
        let base = d.declaration.kind == .subscript ? "[" : "("
        let close = d.declaration.kind == .subscript ? "]" : ")"
        let ps = d.parameters
        let optional = ps.indices.filter { ps[$0].defaultValue != nil || ps[$0].type.hasSuffix("...") }
        let capped = Array(optional.prefix(14))
        var result: [String: [ReadParameter]] = [:]
        for mask in 0..<(1 << capped.count) {
            var omitted: Set<Int> = []
            for (bit, index) in capped.enumerated() where mask & (1 << bit) != 0 { omitted.insert(index) }
            let written = ps.indices.filter { !omitted.contains($0) }.map { ps[$0] }
            var maxTrailing = 0
            if d.declaration.kind != .subscript {
                for p in written.reversed() {
                    if Reader.isFunctionType(p.type), !p.isAutoclosure { maxTrailing += 1 } else { break }
                }
            }
            for k in 0...maxTrailing {
                let paren = written.prefix(written.count - k)
                let trailing = written.suffix(k)
                var s = base + paren.map { $0.label + ":" }.joined() + close
                for (t, p) in trailing.enumerated() { s += t == 0 ? "{}" : "{" + p.label + ":}" }
                if result[s] == nil { result[s] = written }
            }
        }
        return result
    }

    /// The outermost concrete type of a parameter's type, or nil when it is open (a generic parameter,
    /// `some`, `any`, `Self`, an `@autoclosure`). Interfaces qualify every concrete type with its
    /// module, so a bare name is a generic parameter. Optionality is ignored (`T` converts to `T?`).
    static func head(_ p: ReadParameter) -> String? {
        if p.isAutoclosure { return nil }
        var t = Substring(p.type)
        while true {
            t = t.drop { $0 == " " }
            if let word = ["inout ", "borrowing ", "consuming ", "sending ", "__owned ", "__shared ", "isolated "].first(where: { t.hasPrefix($0) }) {
                t = t.dropFirst(word.count)
            } else if t.hasPrefix("@") {
                t = t.drop { $0 != " " }
            } else {
                break
            }
        }
        if Reader.isFunctionType(String(t)) { return "->" }
        while t.hasSuffix("?") || t.hasSuffix("!") || t.hasSuffix(" ") { t = t.dropLast() }
        if t.hasPrefix("[") { return "[" }
        if t.hasPrefix("(") { return "(" }
        if t.hasPrefix("some ") || t.hasPrefix("any ") || t.hasPrefix("repeat ") { return nil }
        let name = t.prefix { $0 != "<" }.replacingOccurrences(of: "::", with: ".")
        return name.contains(".") && !name.hasPrefix("Self.") ? name : nil
    }

    /// Whether one call of the shape could type-check against both declarations, as far as the
    /// written parameters' types tell: false only when some position has two different concrete
    /// outermost types.
    static func couldTakeTheSameCall(_ a: [ReadParameter], _ b: [ReadParameter]) -> Bool {
        guard a.count == b.count else { return true }
        for (x, y) in zip(a, b) {
            if let hx = head(x), let hy = head(y), hx != hy { return false }
        }
        return true
    }

    /// Whether a call of this shape could reach the original itself without a wrapper: an initializer or a
    /// subscript keeps its English base name, so a shape that writes no translated label (only `_`, and
    /// `wrappedValue` of a property wrapper) reaches the original as English does (D-0061).
    static func reachesOriginal(_ shape: String, _ d: ReadDeclaration) -> Bool {
        guard d.declaration.kind == .initializer || d.declaration.kind == .subscript else { return false }
        var labels: [String] = []
        var current = ""
        for c in shape {
            if c == ":" { labels.append(current); current = "" } else if "([{}])".contains(c) { current = "" } else { current.append(c) }
        }
        return labels.allSatisfy { $0 == "_" || ($0 == "wrappedValue" && d.parentIsPropertyWrapper) }
    }

    static func relevantShapes(_ d: ReadDeclaration) -> Set<String> {
        shapes(d).filter { !reachesOriginal($0, d) }
    }

    /// A shape written as a call: `cover(_:)`, `show {}`, `show(align:) {}`, `init(_:action:)`,
    /// `subscript(_:slot:)`, a property's bare name.
    static func callText(_ shape: String, base: String) -> String {
        if shape == "." { return base }
        var paren = ""
        var rest = Substring(shape)
        if let close = rest.firstIndex(where: { $0 == ")" || $0 == "]" }) {
            paren = String(rest[rest.index(after: rest.startIndex)..<close])
            rest = rest[rest.index(after: close)...]
        }
        var trailing: [String] = []
        while let open = rest.firstIndex(of: "{"), let close = rest.firstIndex(of: "}") {
            trailing.append(String(rest[rest.index(after: open)..<close]))
            rest = rest[rest.index(after: close)...]
        }
        var text = base
        if !(paren.isEmpty && !trailing.isEmpty) { text += "(" + paren + ")" }
        for (n, t) in trailing.enumerated() { text += n == 0 ? " {}" : " " + t + " {}" }
        return text
    }

    static func gap(of skip: UnwrappedReason?, _ d: ReadDeclaration) -> OverloadGap {
        if d.disfavoredSkip, skip == .unsupportedFeature { return .disfavoredOriginal }
        switch skip {
        case .variadic?: return .variadic
        case .deprecated?: return .deprecated
        case .missingWords?: return .missingWords
        case .ambiguousWords?: return .ambiguousWords
        case .keywordWord?: return .keywordWord
        default: return .unsupportedFeature
        }
    }
}

extension BibliotekManifest {
    /// What `gikh bridge --families` prints: one line per ``incompleteFamilies`` item, then a count by gap.
    public var familiesText: String {
        var t = ""
        for g in incompleteFamilies {
            t += "\(g.namespace.path) \(g.english.text): \(g.gap.rawValue)"
            if !g.words.isEmpty { t += " (" + g.words.joined(separator: ", ") + ")" }
            t += "; shares \(g.shape) with " + g.siblings.map(\.text).joined(separator: ", ") + "\n"
        }
        let counts = OverloadGap.allCases.compactMap { gap -> String? in
            let n = incompleteFamilies.filter { $0.gap == gap }.count
            return n == 0 ? nil : "\(gap.rawValue) \(n)"
        }
        t += "\(incompleteFamilies.count) overloads in incomplete families" + (counts.isEmpty ? "" : ": " + counts.joined(separator: ", ")) + "\n"
        return t
    }
}

extension BibliotekGenerating {

    // MARK: Families (D-0084 items 1 to 5)

    struct FamilyResult {
        /// The selected symbols' outcomes in selection order, then the added overloads' (`added`).
        var outcomes: [BibliotekOutcome]
        var unwrappedOverloads: [UnwrappedOverload]
        var gaps: [FamilyGap]
    }

    static func families(
        _ prepared: Prepared, outcomes initial: [BibliotekOutcome], translator: BibliotekTranslator
    ) -> FamilyResult {
        var outcomes = initial
        let decls = prepared.declarations
        var byKey: [String: [Int]] = [:]
        for (index, d) in decls.enumerated() {
            byKey[d.declaration.namespace.path + " " + d.declaration.english.text, default: []].append(index)
        }
        func sigKey(_ d: ReadDeclaration) -> String { d.declaration.namespace.path + " " + d.declaration.english.text }
        func nodeKey(_ i: Int) -> String { decls[i].declaration.namespace.path + "|" + decls[i].shapeKey }
        // Groups: one namespace, one English base name, static or not, called or read. One node per shape key;
        // unavailable overloads and default implementations of a requirement are not nodes.
        var groups: [String: [Int]] = [:]
        var groupOf: [String: String] = [:]
        var seen: Set<String> = []
        for (index, d) in decls.enumerated() {
            let k = d.declaration.kind
            guard k != .type, d.declaration.skip != .unavailable else { continue }
            guard seen.insert(nodeKey(index)).inserted else { continue }
            let property = k == .variable || (k == .enumCase && d.declaration.english.argumentLabels == nil)
            let key = [d.declaration.namespace.path, d.declaration.english.baseName, d.isStatic || k == .enumCase ? "static" : "",
                       property ? "property" : "call"].joined(separator: "|")
            groups[key, default: []].append(index)
            groupOf[nodeKey(index)] = key
        }
        for key in groups.keys {
            let ds = groups[key]!
            let requirementSigs = Set(ds.filter { decls[$0].declaration.contexts.contains(.requirement) }.map { decls[$0].declaration.english.text })
            groups[key] = ds.filter { decls[$0].declaration.contexts.contains(.requirement) || !requirementSigs.contains(decls[$0].declaration.english.text) }
        }
        var shapeCache: [Int: Set<String>] = [:]
        func shapes(_ i: Int) -> Set<String> {
            if let s = shapeCache[i] { return s }
            let s = BibliotekFamilies.relevantShapes(decls[i])
            shapeCache[i] = s
            return s
        }
        func share(_ a: Int, _ b: Int) -> Bool { !shapes(a).isDisjoint(with: shapes(b)) }
        func outcomeIndex() -> [String: Int] {
            var r: [String: Int] = [:]
            for (i, o) in outcomes.enumerated() { r[o.symbol.namespace.path + " " + o.symbol.english.text] = i }
            return r
        }
        // Candidates: overloads of a selected or added signature that no rule of their own skips.
        func isCandidate(_ i: Int, _ index: [String: Int]) -> Bool {
            decls[i].declaration.skip == nil && index[sigKey(decls[i])] != nil
        }
        // Item 1 (R1): completion. Every overload that no rule of its own skips and that shares a call shape with a
        // candidate is added (fixpoint).
        var added: Set<String> = []
        var changed = true
        while changed {
            changed = false
            let index = outcomeIndex()
            for key in groups.keys.sorted(by: BibliotekRules.scalarLess) {
                let ds = groups[key]!
                let cands = ds.filter { isCandidate($0, index) }
                guard !cands.isEmpty else { continue }
                for i in ds where decls[i].declaration.skip == nil && index[sigKey(decls[i])] == nil {
                    guard cands.contains(where: { share($0, i) }) else { continue }
                    guard !added.contains(sigKey(decls[i])) else { continue }
                    var senses: [String: String] = [:]
                    for c in cands where share(c, i) {
                        if let o = index[sigKey(decls[c])] { senses.merge(outcomes[o].symbol.senses) { a, _ in a } }
                    }
                    let keys = Set(lookupKeys(decls[i].declaration.english, translator: translator))
                    senses = senses.filter { keys.contains($0.key) }
                    let symbol = SelectedSymbol(
                        namespace: decls[i].declaration.namespace, english: decls[i].declaration.english,
                        location: SourceLocation(file: prepared.interfaces[decls[i].interfaceIndex].source.file, line: decls[i].declaration.line),
                        senses: senses)
                    added.insert(sigKey(decls[i]))
                    var o = outcome(symbol, declarations: candidates((byKey[sigKey(decls[i])] ?? []).map { decls[$0] }), translator: translator)
                    o.added = true
                    outcomes.append(o)
                    changed = true
                }
            }
        }
        // Item 2 (R2): withholding. A component of candidates (by shared call shapes) that contains a candidate whose words
        // fail is not wrapped at all; repeated because withholding a signature withholds all its overloads.
        let wordReasons: Set<UnwrappedReason> = [.missingWords, .ambiguousWords, .keywordWord]
        var causes: [String: [Int]] = [:]  // withheld signature -> causing declarations
        var withheldAny = true
        while withheldAny {
            withheldAny = false
            let index = outcomeIndex()
            for key in groups.keys.sorted(by: BibliotekRules.scalarLess) {
                let cands = groups[key]!.filter { isCandidate($0, index) }
                guard !cands.isEmpty else { continue }
                var parent = Array(cands.indices)
                func find(_ x: Int) -> Int { var x = x; while parent[x] != x { parent[x] = parent[parent[x]]; x = parent[x] }; return x }
                for a in cands.indices { for b in cands.indices where b > a && share(cands[a], cands[b]) { parent[find(a)] = find(b) } }
                var comps: [Int: [Int]] = [:]
                for a in cands.indices { comps[find(a), default: []].append(cands[a]) }
                for comp in comps.values {
                    let bad = comp.filter { i in
                        guard let o = index[sigKey(decls[i])] else { return false }
                        if let u = outcomes[o].unwrapped { return wordReasons.contains(u.reason) && causes[sigKey(decls[i])] == nil }
                        return false
                    }
                    let badCauses = bad + comp.flatMap { causes[sigKey(decls[$0])] ?? [] }
                    guard !badCauses.isEmpty else { continue }
                    for i in comp {
                        guard let o = index[sigKey(decls[i])], outcomes[o].entry != nil else { continue }
                        // withhold this signature
                        var words: [String] = []
                        var reason: UnwrappedReason = .keywordWord
                        let ordered = Array(Set(badCauses)).sorted { less((decls[$0].declaration.namespace, decls[$0].declaration.english), (decls[$1].declaration.namespace, decls[$1].declaration.english)) }
                        for c in ordered {
                            guard let co = index[sigKey(decls[c])], let u = outcomes[co].unwrapped else { continue }
                            for w in u.words where !words.contains(w) { words.append(w) }
                            if u.reason == .missingWords { reason = .missingWords } else if u.reason == .ambiguousWords, reason != .missingWords { reason = .ambiguousWords }
                        }
                        outcomes[o].entry = nil
                        outcomes[o].declarations = []
                        outcomes[o].unwrapped = UnwrappedSymbol(namespace: outcomes[o].symbol.namespace, english: outcomes[o].symbol.english,
                                                               reason: reason, fallback: .untranslated, words: words)
                        causes[sigKey(decls[i])] = ordered
                        withheldAny = true
                    }
                }
            }
        }
        // Item 5 (R4): a shared call shape that writes a Yiddish label reaches only wrappers. When the overload English
        // takes for it (approximated: the one with the fewest parameters, if unique) has a wrapper disfavored only
        // because English calls could reach it (D-0061 item 2(b)), every other wrapper of that shape that could take
        // the same call (no written parameter with another concrete outermost type) is disfavored too, so the
        // ranking among the wrappers stays that of the originals.
        do {
            var wrapped: [(o: Int, k: Int, group: String)] = []
            for (oi, o) in outcomes.enumerated() where o.entry != nil {
                for (k, d) in o.declarations.enumerated() {
                    guard let g = groupOf[d.declaration.namespace.path + "|" + d.shapeKey] else { continue }
                    wrapped.append((oi, k, g))
                }
            }
            let byGroup = Dictionary(grouping: wrapped.indices, by: { wrapped[$0].group })
            for key in byGroup.keys.sorted(by: BibliotekRules.scalarLess) {
                let members = byGroup[key]!
                guard members.count > 1 else { continue }
                func decl(_ m: Int) -> ReadDeclaration { outcomes[wrapped[m].o].declarations[wrapped[m].k] }
                var byShape: [String: [Int]] = [:]
                var written: [Int: [String: [ReadParameter]]] = [:]
                for m in members {
                    written[m] = BibliotekFamilies.shapeParameters(decl(m))
                    for s in BibliotekFamilies.relevantShapes(decl(m)) { byShape[s, default: []].append(m) }
                }
                for s in byShape.keys.sorted(by: BibliotekRules.scalarLess) {
                    let ms = byShape[s]!
                    guard ms.count > 1 else { continue }
                    let fewest = ms.map { decl($0).parameters.count }.min()!
                    let winners = ms.filter { decl($0).parameters.count == fewest }
                    guard winners.count == 1, let w = winners.first else { continue }
                    let wd = decl(w)
                    guard wd.reachableWithoutALabel, !wd.originalIsDisfavored else { continue }
                    for m in ms where m != w {
                        guard BibliotekFamilies.couldTakeTheSameCall(written[w]?[s] ?? [], written[m]?[s] ?? []) else { continue }
                        outcomes[wrapped[m].o].declarations[wrapped[m].k].familyDisfavored = true
                    }
                }
            }
        }
        // Item 3 (R3) and the record.
        let index = outcomeIndex()
        var wrappedNodes: Set<String> = []
        for o in outcomes where o.entry != nil { for d in o.declarations { wrappedNodes.insert(d.declaration.namespace.path + "|" + d.shapeKey) } }
        func label(_ d: ReadDeclaration) -> String { prepared.interfaces[d.interfaceIndex].source.file }
        func order(_ a: (Namespace, Signature, Int, Int), _ b: (Namespace, Signature, Int, Int)) -> Bool {
            if !BibliotekRules.sameScalars(a.0.path, b.0.path) { return BibliotekRules.scalarLess(a.0.path, b.0.path) }
            if !BibliotekRules.sameScalars(a.1.text, b.1.text) { return BibliotekRules.scalarLess(a.1.text, b.1.text) }
            if a.2 != b.2 { return a.2 < b.2 }
            return a.3 < b.3
        }
        func sigs(_ ids: [Int]) -> [Signature] {
            var texts: [String] = []
            for i in ids where !texts.contains(decls[i].declaration.english.text) { texts.append(decls[i].declaration.english.text) }
            return texts.sorted(by: BibliotekRules.scalarLess).compactMap { SignatureGrammar.parse($0) }
        }
        func firstShape(_ i: Int, _ partners: [Int]) -> String {
            let texts = partners.flatMap { shapes($0).intersection(shapes(i)) }.map { BibliotekFamilies.callText($0, base: decls[i].declaration.english.baseName) }
            return texts.sorted(by: BibliotekRules.scalarLess).first ?? ""
        }
        // R2 records only the overloads whose missing words withheld a wrapper.
        let recordedCauses = Set(causes.values.flatMap { $0 })
        var gaps: [FamilyGap] = []
        for key in groups.keys {
            let ds = groups[key]!
            for i in ds {
                let d = decls[i]
                if let skip = d.declaration.skip {
                    // R3: an overload a rule of its own skips, sharing a call shape with a wrapped one.
                    let partners = ds.filter { wrappedNodes.contains(nodeKey($0)) && share($0, i) }
                    guard !partners.isEmpty else { continue }
                    gaps.append(FamilyGap(namespace: d.declaration.namespace, english: d.declaration.english,
                        gap: BibliotekFamilies.gap(of: skip, d), words: [], siblings: sigs(partners), shape: firstShape(i, partners),
                        interface: label(d), line: d.declaration.line))
                } else if let o = index[sigKey(d)], let u = outcomes[o].unwrapped, wordReasons.contains(u.reason), causes[sigKey(d)] == nil,
                    recordedCauses.contains(i) {
                    // R2: a candidate whose words fail; its siblings are the candidates it shares a call shape with.
                    let partners = ds.filter { $0 != i && isCandidate($0, index) && share($0, i) }
                    guard !partners.isEmpty else { continue }
                    let gap: OverloadGap = u.reason == .missingWords ? .missingWords : u.reason == .ambiguousWords ? .ambiguousWords : .keywordWord
                    gaps.append(FamilyGap(namespace: d.declaration.namespace, english: d.declaration.english, gap: gap, words: u.words,
                        siblings: sigs(partners), shape: firstShape(i, partners), interface: label(d), line: d.declaration.line))
                }
            }
        }
        gaps.sort { a, b in
            let ia = prepared.interfaces.firstIndex { $0.source.file == a.interface } ?? 0
            let ib = prepared.interfaces.firstIndex { $0.source.file == b.interface } ?? 0
            return order((a.namespace, a.english, ia, a.line), (b.namespace, b.english, ib, b.line))
        }
        // Overloads of wrapped signatures without a wrapper (task 0107).
        var overloads: [(UnwrappedOverload, Int)] = []
        for o in outcomes where o.entry != nil {
            let all = candidates((byKey[o.symbol.namespace.path + " " + o.symbol.english.text] ?? []).map { decls[$0] })
            let done = Set(o.declarations.map(\.shapeKey))
            for d in all where !done.contains(d.shapeKey) {
                guard let skip = d.declaration.skip, skip != .unavailable, skip != .noRenameNeeded else { continue }
                overloads.append((UnwrappedOverload(namespace: d.declaration.namespace, english: d.declaration.english,
                    gap: BibliotekFamilies.gap(of: skip, d), interface: label(d), line: d.declaration.line), d.interfaceIndex))
            }
        }
        overloads.sort { order(($0.0.namespace, $0.0.english, $0.1, $0.0.line), ($1.0.namespace, $1.0.english, $1.1, $1.0.line)) }
        return FamilyResult(outcomes: outcomes, unwrappedOverloads: overloads.map(\.0), gaps: gaps)
    }
}
