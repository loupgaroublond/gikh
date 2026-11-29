// W06 design scratch: reference implementation of A→B and B→A (not repository code).

import Foundation
import SwiftParser
import SwiftParserDiagnostics
import SwiftSyntax

public struct RefIssue: CustomStringConvertible, Hashable {
    public var line: Int
    public var column: Int
    public var kind: String      // untranslated | ambiguous | kept | resolved | keyword-collision | error
    public var name: String
    public var detail: String
    public var description: String { "\(line):\(column): \(kind) \(name) \(detail)" }
}

/// One project-dictionary entry proposed by A→B (dictionary 3).
public struct RefD3: Hashable {
    public var namespace: String
    public var english: String
    public var yiddish: String
}

public struct RefNameStat {
    public var role: String
    public var english: String
    public var yiddish: String
    public var outcome: String   // translated | partial | english | ambiguous | kept | digits
}

public struct RefAToBOptions {
    /// Roles whose names A→B leaves as written (reported as "kept").
    public var keepRoles: Set<String> = ["compilationCondition"]
    /// Dictionaries 2, 3 (and 5) entries used to settle ambiguous words by name.
    public var entries: [DictionaryEntry] = []
    /// The project's English module name (namespaces of dictionary 3).
    public var module: String = "Main"
    public init() {}
}

public enum RefAToB {

    // MARK: Roles (copy of ModeBRoles' rules)

    static func role(of token: TokenSyntax) -> (String, Bool) {
        var child = Syntax(token)
        while let parent = child.parent {
            if parent.is(IfConfigClauseSyntax.self), child.keyPathInParent == \IfConfigClauseSyntax.condition {
                return ("compilationCondition", false)
            }
            child = parent
        }
        guard let keyPath = token.keyPathInParent, let parent = token.parent else { return ("other", false) }
        if keyPath == \IdentifierTypeSyntax.name, parent.keyPathInParent == \AttributeSyntax.attributeName {
            return ("attribute", false)
        }
        if keyPath == \MemberTypeSyntax.name, parent.keyPathInParent == \AttributeSyntax.attributeName {
            return ("attribute", false)
        }
        switch keyPath {
        case \ImportPathComponentSyntax.name: return ("module", false)
        case \MacroExpansionExprSyntax.macroName, \MacroExpansionDeclSyntax.macroName: return ("macro", false)
        case \MacroDeclSyntax.name: return ("macro", true)
        case \StructDeclSyntax.name, \ClassDeclSyntax.name, \EnumDeclSyntax.name, \ProtocolDeclSyntax.name,
            \ActorDeclSyntax.name, \TypeAliasDeclSyntax.name, \AssociatedTypeDeclSyntax.name,
            \GenericParameterSyntax.name, \PrimaryAssociatedTypeSyntax.name:
            return ("type", true)
        case \IdentifierTypeSyntax.name, \MemberTypeSyntax.name: return ("type", false)
        case \FunctionDeclSyntax.name, \IdentifierPatternSyntax.identifier, \EnumCaseElementSyntax.name,
            \AccessorParametersSyntax.name, \ClosureParameterSyntax.firstName, \ClosureParameterSyntax.secondName,
            \ClosureShorthandParameterSyntax.name, \ClosureCaptureSyntax.name, \FunctionParameterSyntax.secondName,
            \EnumCaseParameterSyntax.secondName:
            return ("value", true)
        case \FunctionParameterSyntax.firstName, \EnumCaseParameterSyntax.firstName: return ("argumentLabel", true)
        case \TupleTypeElementSyntax.firstName, \TupleTypeElementSyntax.secondName, \TuplePatternElementSyntax.label:
            return ("tupleLabel", true)
        case \DeclNameArgumentSyntax.name, \MultipleTrailingClosureElementSyntax.label: return ("argumentLabel", false)
        case \LabeledExprSyntax.label:
            let inTuple = parent.parent?.keyPathInParent == \TupleExprSyntax.elements
            return (inTuple ? "tupleLabel" : "argumentLabel", false)
        case \DeclReferenceExprSyntax.baseName:
            switch parent.keyPathInParent {
            case \MemberAccessExprSyntax.declName, \KeyPathPropertyComponentSyntax.declName: return ("member", false)
            default: return ("value", false)
            }
        default: return ("other", false)
        }
    }

    static func same(_ a: String, _ b: String) -> Bool { a.unicodeScalars.elementsEqual(b.unicodeScalars) }

    // MARK: Name conversion with $ and backticks

    /// English name token text → (Yiddish text, issues of the word conversion).
    static func toYiddish(_ text: String, conv: NameConverter) -> (String, [ConversionIssue]) {
        var t = text
        var prefix = "", suffix = ""
        if t.hasPrefix("`") && t.hasSuffix("`") && t.count >= 2 {
            prefix = "`"; suffix = "`"; t = String(t.dropFirst().dropLast())
        }
        if t.hasPrefix("$") {
            prefix += "$"; t = String(t.dropFirst())
            if t.isEmpty || t.allSatisfy(\.isNumber) { return (text, []) }
        }
        let c = conv.toYiddish(t)
        return (prefix + c.text + suffix, c.issues)
    }

    static func toEnglish(_ text: String, conv: NameConverter) -> (String, [ConversionIssue]) {
        var t = text
        var prefix = "", suffix = ""
        if t.hasPrefix("`") && t.hasSuffix("`") && t.count >= 2 {
            prefix = "`"; suffix = "`"; t = String(t.dropFirst().dropLast())
        }
        if t.hasPrefix("$") {
            prefix += "$"; t = String(t.dropFirst())
            if t.isEmpty || t.allSatisfy({ $0.isASCII && $0.isNumber }) { return (text, []) }
        }
        let c = conv.toEnglish(t)
        return (prefix + c.text + suffix, c.issues)
    }

    /// toYiddish with chosen senses: `senses[englishWord]` is the Yiddish to use for an ambiguous word.
    public static func convert(_ english: String, lexicon: Lexicon, senses: [String: String]) -> NameConversion {
        var byEnglish: [String: [LexiconEntry]] = [:]
        for e in lexicon.entries { if let en = e.english { byEnglish[en, default: []].append(e) } }
        return NameConversionAlgorithm.toYiddish(english) { w in
            let all = byEnglish[w] ?? []
            if all.count > 1, let chosen = senses[w] { return all.filter { same($0.yiddish, chosen) } }
            return all
        }
    }

    // MARK: A→B

    public struct AToB {
        public var output: String          // fmt form
        public var bare: String            // before fmt
        public var issues: [RefIssue]
        public var stats: [RefNameStat]
        public var englishNames: [String]
        public var d3: [RefD3] = []
    }

    /// A→B: Mode A → Mode B in fmt form.
    public static func aToB(
        _ a: String, conv: NameConverter, keywords: KeywordTable, spellings: RefSpellings,
        options: RefAToBOptions = RefAToBOptions()
    ) throws -> AToB {
        // Rewrites (AB §4.1): bare regex → #/…/#, "/(" in string text → \u{2F}(.
        do {
            let t0 = Parser.parse(source: a)
            var inserts: [(Int, String, String)] = []   // utf8 offset, text to insert, warning kind
            var replaceSlash: [(Int, String)] = []        // utf8 offset of "/", replacement
            final class RV: SyntaxVisitor {
                var regexes: [RegexLiteralExprSyntax] = []
                var segments: [(StringSegmentSyntax, Int)] = []
                override func visit(_ n: RegexLiteralExprSyntax) -> SyntaxVisitorContinueKind { regexes.append(n); return .skipChildren }
                override func visit(_ n: StringLiteralExprSyntax) -> SyntaxVisitorContinueKind {
                    let pounds = n.openingPounds?.text.count ?? 0
                    for seg in n.segments { if let ss = seg.as(StringSegmentSyntax.self) { segments.append((ss, pounds)) } }
                    return .visitChildren
                }
            }
            let rv = RV(viewMode: .sourceAccurate); rv.walk(t0)
            for r in rv.regexes where r.openingPounds == nil {
                inserts.append((r.openingSlash.positionAfterSkippingLeadingTrivia.utf8Offset, "#", "bare-regex"))
                inserts.append((r.closingSlash.endPositionBeforeTrailingTrivia.utf8Offset, "#", ""))
            }
            for (seg, n) in rv.segments {
                let text = Array(seg.content.text.utf8)
                let base = seg.content.positionAfterSkippingLeadingTrivia.utf8Offset
                var i = 0
                while i < text.count {
                    if text[i] == UInt8(ascii: "/") {
                        var j = i + 1, h = 0
                        while j < text.count, text[j] == UInt8(ascii: "#") { j += 1; h += 1 }
                        if h == n, j < text.count, text[j] == UInt8(ascii: "(") {
                            replaceSlash.append((base + i, "\\" + String(repeating: "#", count: n) + "u{2F}"))
                        }
                    }
                    i += 1
                }
            }
            if !inserts.isEmpty || !replaceSlash.isEmpty {
                var bytes = Array(a.utf8)
                var edits: [(Int, Int, [UInt8])] = inserts.map { ($0.0, 0, Array($0.1.utf8)) } + replaceSlash.map { ($0.0, 1, Array($0.1.utf8)) }
                edits.sort { $0.0 > $1.0 }
                for (o, len, t) in edits { bytes.replaceSubrange(o..<(o + len), with: t) }
                var r = try aToB(String(decoding: bytes, as: UTF8.self), conv: conv, keywords: keywords, spellings: spellings, options: options)
                let cs0 = Array(a.unicodeScalars); let pos0 = ModeBCharacters.positions(cs0)
                var sAt: [Int: Int] = [:]; var u0 = 0
                for (k, sc) in cs0.enumerated() { sAt[u0] = k; u0 += UTF8.width(sc) }
                var extra: [RefIssue] = []
                for (o, _, kind) in inserts where kind == "bare-regex" { let p = pos0[sAt[o]!]; extra.append(RefIssue(line: p.line, column: p.column, kind: "bare-regex", name: "", detail: "")) }
                for (o, _) in replaceSlash { let p = pos0[sAt[o]!]; extra.append(RefIssue(line: p.line, column: p.column, kind: "slash-paren", name: "", detail: "")) }
                r.issues = (extra + r.issues).sorted { ($0.line, $0.column) < ($1.line, $1.column) }
                return r
            }
        }
        let tree = Parser.parse(source: a)
        let diags = ParseDiagnosticsGenerator.diagnostics(for: tree)
        let cs = Array(a.unicodeScalars)
        var scalarAtUTF8: [Int: Int] = [:]
        var u = 0
        for (k, s) in cs.enumerated() { scalarAtUTF8[u] = k; u += UTF8.width(s) }
        scalarAtUTF8[u] = cs.count
        let positions = ModeBCharacters.positions(cs)
        var issues: [RefIssue] = []
        if let d = diags.first {
            let p = positions[scalarAtUTF8[d.position.utf8Offset] ?? 0]
            issues.append(RefIssue(line: p.line, column: p.column, kind: "error", name: "", detail: "syntax: \(d.message)"))
        }
        let flipped: [Unicode.Scalar]
        do { flipped = Array(try SlashFlip.toModeB(a).unicodeScalars) } catch {
            throw error
        }
        precondition(flipped.count == cs.count)
        var stats: [RefNameStat] = []
        var englishNames: [String] = []
        var replacements: [(Int, Int, String)] = []
        for tok in tree.tokens(viewMode: .sourceAccurate) {
            guard let start = scalarAtUTF8[tok.positionAfterSkippingLeadingTrivia.utf8Offset] else { continue }
            let text = tok.text
            let end = start + text.unicodeScalars.count
            let p = positions[start]
            var isKeyword = false
            switch tok.tokenKind {
            case .keyword: isKeyword = true
            case .identifier:
                if text == "Type" || text == "Protocol", tok.parent?.keyPathInParent == \MemberAccessExprSyntax.declName {
                    isKeyword = true
                }
                if tok.keyPathInParent == \DeclModifierDetailSyntax.detail { isKeyword = true }
            case .dollarIdentifier: break
            default: if text.hasPrefix("#") && text.count > 1 { isKeyword = true }
            }
            if isKeyword {
                if let y = keywords.yiddish(forEnglish: text) { replacements.append((start, end, y)) } else {
                    issues.append(RefIssue(line: p.line, column: p.column, kind: "untranslated-keyword", name: text, detail: ""))
                }
                continue
            }
            let isName: Bool
            switch tok.tokenKind {
            case .identifier, .dollarIdentifier: isName = true
            default: isName = false
            }
            guard isName else { continue }
            let (role, _) = role(of: tok)
            englishNames.append(text)
            if options.keepRoles.contains(role) {
                stats.append(RefNameStat(role: role, english: text, yiddish: text, outcome: "kept"))
                issues.append(RefIssue(line: p.line, column: p.column, kind: "kept", name: text, detail: "role \(role)"))
                continue
            }
            var (y, conversionIssues) = toYiddish(text, conv: conv)
            do {
                let bare = text.trimmingCharacters(in: CharacterSet(charactersIn: "`$"))
                var cands: [String] = []
                for e in options.entries {
                    let ns = e.namespace.path
                    switch role {
                    case "attribute", "macro":
                        if ns == "#macro", e.english.baseName == bare { cands.append(e.yiddish.baseName) }
                    case "module":
                        if ns == "#module", e.english.baseName == bare { cands.append(e.yiddish.baseName) }
                    case "argumentLabel":
                        if ns.hasPrefix("#") { continue }
                        for (i, l) in (e.english.argumentLabels ?? []).enumerated() where l == bare { cands.append(e.yiddish.argumentLabels![i]) }
                    default:
                        if ns.hasPrefix("#") { continue }
                        if e.english.baseName == bare { cands.append(e.yiddish.baseName) }
                    }
                }
                var distinct: [String] = []
                for c in cands where !distinct.contains(where: { same($0, c) }) { distinct.append(c) }
                let wasAmbiguous = conversionIssues.contains(where: { if case .ambiguous = $0 { return true } else { return false } })
                if distinct.count == 1 {
                    let newY = text.replacingOccurrences(of: bare, with: distinct[0])
                    if !same(newY, y) || wasAmbiguous {
                        issues.append(RefIssue(line: p.line, column: p.column, kind: "resolved", name: text, detail: "by name → \(distinct[0])"))
                    }
                    y = newY
                    conversionIssues = []
                } else if distinct.count > 1 {
                    issues.append(RefIssue(line: p.line, column: p.column, kind: "ambiguous-entries", name: text, detail: distinct.joined(separator: "|")))
                }
            }
            var outcome = "translated"
            if same(y, text) {
                outcome = conversionIssues.isEmpty ? "digits" : "english"
            } else if !conversionIssues.isEmpty { outcome = "partial" }
            for ci in conversionIssues {
                switch ci {
                case .untranslated(let w):
                    issues.append(RefIssue(line: p.line, column: p.column, kind: "untranslated", name: text, detail: w))
                case .ambiguous(let w, let cands):
                    outcome = outcome == "translated" ? "partial" : outcome
                    if same(y, text) { outcome = "ambiguous" }
                    issues.append(RefIssue(line: p.line, column: p.column, kind: "ambiguous", name: text, detail: w + " → " + cands.map(\.yiddish).joined(separator: "|")))
                case .unsupportedName:
                    issues.append(RefIssue(line: p.line, column: p.column, kind: "unsupported", name: text, detail: ""))
                }
            }
            stats.append(RefNameStat(role: role, english: text, yiddish: y, outcome: outcome))
            if !same(y, text) {
                // A whole name equal to a keyword word that is not this name's keyword reading.
                if let kwEnglish = keywords.english(forYiddish: y.trimmingCharacters(in: CharacterSet(charactersIn: "`"))),
                    kwEnglish != text.trimmingCharacters(in: CharacterSet(charactersIn: "`"))
                {
                    issues.append(RefIssue(line: p.line, column: p.column, kind: "keyword-collision", name: text, detail: "\(y) is the keyword \(kwEnglish)"))
                    continue
                }
                replacements.append((start, end, y))
            }
        }
        // Dictionary 3 entries for declarations that do not round-trip by words alone.
        var yiddishAt: [Int: String] = [:]
        for (s0, _, y) in replacements { yiddishAt[s0] = y }
        func yid(_ t: TokenSyntax) -> String {
            let st = scalarAtUTF8[t.positionAfterSkippingLeadingTrivia.utf8Offset]!
            return yiddishAt[st] ?? t.text
        }
        var d3: [RefD3] = []
        final class DV: SyntaxVisitor {
            var decls: [FunctionDeclSyntax] = []
            override func visit(_ n: FunctionDeclSyntax) -> SyntaxVisitorContinueKind { decls.append(n); return .visitChildren }
        }
        let dv = DV(viewMode: .sourceAccurate); dv.walk(tree)
        for d in dv.decls {
            var enclosing: [String] = []
            var n = Syntax(d).parent
            while let p = n {
                if let s = p.as(StructDeclSyntax.self) { enclosing.append(s.name.text) }
                else if let s = p.as(ClassDeclSyntax.self) { enclosing.append(s.name.text) }
                else if let s = p.as(EnumDeclSyntax.self) { enclosing.append(s.name.text) }
                else if let s = p.as(ExtensionDeclSyntax.self) { enclosing.append(s.extendedType.trimmedDescription) }
                n = p.parent
            }
            let labelsE = d.signature.parameterClause.parameters.map { $0.firstName.text }
            let labelsY = d.signature.parameterClause.parameters.map { $0.firstName.tokenKind == .wildcard ? "_" : yid($0.firstName) }
            let english = Signature(baseName: d.name.text, argumentLabels: labelsE)
            let yiddish = Signature(baseName: yid(d.name), argumentLabels: labelsY)
            let back = ([yiddish.baseName] + labelsY).map { $0 == "_" ? "_" : conv.toEnglish($0).text }
            if back != [english.baseName] + labelsE {
                d3.append(RefD3(namespace: ([options.module] + enclosing.reversed()).joined(separator: "."), english: english.text, yiddish: yiddish.text))
            }
        }
        var result = String.UnicodeScalarView()
        var k = 0
        for (s, e, y) in replacements.sorted(by: { $0.0 < $1.0 }) {
            result.append(contentsOf: flipped[k..<s]); result.append(contentsOf: y.unicodeScalars); k = e
        }
        result.append(contentsOf: flipped[k...])
        let bare = String(result)
        let formatted = try RefFormat.format(bare, spellings: spellings).output
        return AToB(output: formatted, bare: bare, issues: issues, stats: stats, englishNames: englishNames, d3: d3)
    }

    // MARK: B→A

    public struct BToA {
        public var output: String
        public var issues: [RefIssue]
        public var names: Int
    }

    /// Resolver for an ambiguous Yiddish name occurrence: returns the English to use, or nil.
    public typealias Resolver = (_ ordinal: Int, _ use: NameUse, _ candidates: [String]) -> String?

    public static func bToA(_ b: String, conv: NameConverter, keywords: KeywordTable, entries: [DictionaryEntry] = [], resolve: Resolver? = nil) throws -> BToA {
        let parsed = try ModeBParser.parse(b, keywords: keywords)
        var issues: [RefIssue] = []
        for d in parsed.diagnostics.prefix(1) {
            issues.append(RefIssue(line: d.position.line, column: d.position.column, kind: "error", name: "", detail: "syntax: \(d.message)"))
        }
        var nameAt: [Int: (Int, NameUse)] = [:]
        for (i, n) in parsed.names.enumerated() { nameAt[n.range.start.offset] = (i, n) }
        var out = ""
        for t in parsed.lexed.tokens {
            switch t.kind {
            case .marker: continue
            case .word:
                if let (ordinal, n) = nameAt[t.range.start.offset] {
                    let (e, ci) = toEnglish(t.text, conv: conv)
                    var text = e
                    for c in ci {
                        switch c {
                        case .ambiguous(let w, let cands):
                            let names = cands.compactMap(\.english)
                            var byName: [String] = []
                            for e in entries {
                                if n.role == .argumentLabel {
                                    for (i, l) in (e.yiddish.argumentLabels ?? []).enumerated() where same(l, t.text) {
                                        let en = e.english.argumentLabels![i]
                                        if !byName.contains(en) { byName.append(en) }
                                    }
                                } else if same(e.yiddish.baseName, t.text), !byName.contains(e.english.baseName) {
                                    byName.append(e.english.baseName)
                                }
                            }
                            if byName.count == 1 {
                                text = byName[0]
                                issues.append(RefIssue(line: n.range.start.line, column: n.range.start.column, kind: "resolved", name: t.text, detail: "by name → " + byName[0]))
                            } else if let r = resolve?(ordinal, n, byName.isEmpty ? names : byName) {
                                text = r
                                issues.append(RefIssue(line: n.range.start.line, column: n.range.start.column, kind: "resolved", name: t.text, detail: w + " → " + r))
                            } else {
                                issues.append(RefIssue(line: n.range.start.line, column: n.range.start.column, kind: "ambiguous", name: t.text, detail: w + " → " + names.joined(separator: "|")))
                            }
                        case .untranslated(let w):
                            issues.append(RefIssue(line: n.range.start.line, column: n.range.start.column, kind: "untranslated", name: t.text, detail: w))
                        case .unsupportedName:
                            issues.append(RefIssue(line: n.range.start.line, column: n.range.start.column, kind: "unsupported", name: t.text, detail: ""))
                        }
                    }
                    out += text
                } else {
                    out += t.output
                }
            default:
                out += t.output
            }
        }
        return BToA(output: out, issues: issues, names: parsed.names.count)
    }
}
