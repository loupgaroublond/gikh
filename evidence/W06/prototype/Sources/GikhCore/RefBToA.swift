// W06 design scratch: B→A with signature groups, dictionary 3 and the compiler's index.

import Foundation
import SwiftParser
import SwiftSyntax

public struct RefIndexContext {
    public var index: RefIndex
    /// The Mode C file the index knows, and its source map entries (name entries used).
    public var modeCPath: String
    public var map: [RefEntry]
    public init(index: RefIndex, modeCPath: String, map: [RefEntry]) {
        self.index = index; self.modeCPath = modeCPath; self.map = map
    }
}

public enum RefBToA {

    struct Group {
        var isDeclaration: Bool
        var base: Int?                 // lexer token index of the base name (nil: `init`)
        var baseText: String           // Mode B text of the base ("" for init)
        var labels: [(text: String, token: Int?)]   // `_` for none
        var enclosing: [String]        // Mode B names of enclosing types, outermost first
        var yiddish: Signature { Signature(baseName: baseText, argumentLabels: labels.map(\.text)) }
    }

    static func same(_ a: String, _ b: String) -> Bool { a.unicodeScalars.elementsEqual(b.unicodeScalars) }

    /// Label alignment: positions in `declared` matched by `used` (greedy subsequence), or nil.
    static func align(_ used: [String], _ declared: [String]) -> [Int]? {
        var result: [Int] = []
        var j = 0
        for u in used {
            while j < declared.count, !same(declared[j], u) { j += 1 }
            if j == declared.count { return nil }
            result.append(j); j += 1
        }
        return result
    }

    public static func run(
        _ b: String, file: String, module: String, conv: NameConverter, keywords: KeywordTable,
        entries: [DictionaryEntry], index: RefIndexContext?
    ) throws -> RefAToB.BToA {
        let parsed = try ModeBParser.parse(b, keywords: keywords)
        let tokens = parsed.lexed.tokens
        var wordAtOutputStart: [Int: Int] = [:]
        for (i, t) in tokens.enumerated() where t.kind == .word { wordAtOutputStart[t.outputUTF8Range.lowerBound] = i }
        func tokenIndex(_ tok: TokenSyntax) -> Int? { wordAtOutputStart[tok.positionAfterSkippingLeadingTrivia.utf8Offset] }
        let tree = Parser.parse(source: parsed.lexed.output)

        // Groups.
        var groups: [Group] = []
        var groupOfToken: [Int: Int] = [:]
        func enclosingTypes(_ node: Syntax) -> [String] {
            var names: [String] = []
            var n = node.parent
            while let p = n {
                if let s = p.as(StructDeclSyntax.self) { names.append(tokens[tokenIndex(s.name)!].text) }
                else if let s = p.as(ClassDeclSyntax.self) { names.append(tokens[tokenIndex(s.name)!].text) }
                else if let s = p.as(EnumDeclSyntax.self) { names.append(tokens[tokenIndex(s.name)!].text) }
                else if let s = p.as(ExtensionDeclSyntax.self) { names.append(s.extendedType.trimmedDescription) }
                n = p.parent
            }
            return names.reversed()
        }
        final class V: SyntaxVisitor {
            var calls: [FunctionCallExprSyntax] = []
            var decls: [FunctionDeclSyntax] = []
            override func visit(_ n: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind { calls.append(n); return .visitChildren }
            override func visit(_ n: FunctionDeclSyntax) -> SyntaxVisitorContinueKind { decls.append(n); return .visitChildren }
        }
        let v = V(viewMode: .sourceAccurate)
        v.walk(tree)
        for d in v.decls {
            guard let bi = tokenIndex(d.name) else { continue }
            var labels: [(String, Int?)] = []
            for p in d.signature.parameterClause.parameters {
                if let li = tokenIndex(p.firstName) { labels.append((tokens[li].text, li)) } else { labels.append(("_", nil)) }
            }
            groups.append(Group(isDeclaration: true, base: bi, baseText: tokens[bi].text, labels: labels, enclosing: enclosingTypes(Syntax(d))))
        }
        for c in v.calls {
            var baseTok: TokenSyntax?
            if let m = c.calledExpression.as(MemberAccessExprSyntax.self) { baseTok = m.declName.baseName }
            else if let r = c.calledExpression.as(DeclReferenceExprSyntax.self) { baseTok = r.baseName }
            guard let bt = baseTok, let bi = tokenIndex(bt) else { continue }
            var labels: [(String, Int?)] = []
            for a in c.arguments {
                if let l = a.label, let li = tokenIndex(l) { labels.append((tokens[li].text, li)) } else { labels.append(("_", nil)) }
            }
            if c.trailingClosure != nil { labels.append(("_", nil)) }
            for t in c.additionalTrailingClosures {
                if let li = tokenIndex(t.label) { labels.append((tokens[li].text, li)) }
            }
            groups.append(Group(isDeclaration: false, base: bi, baseText: tokens[bi].text, labels: labels, enclosing: []))
        }
        for (gi, g) in groups.enumerated() {
            if let b = g.base { groupOfToken[b] = groupOfToken[b] ?? gi }
            for l in g.labels { if let t = l.token { groupOfToken[t] = gi } }
        }

        func plainEnglish(_ y: String) -> String { RefAToB.toEnglish(y, conv: conv).0 }
        func namespace(_ enclosing: [String]) -> String {
            ([module] + enclosing.map { plainEnglish($0) }).joined(separator: ".")
        }
        func entry(namespace ns: String, yiddish sig: Signature) -> DictionaryEntry? {
            entries.first { $0.namespace.path == ns && same($0.yiddish.text, sig.text) }
        }

        var issues: [RefIssue] = []
        var index = index
        if let ix = index {
            // The map must cover this text exactly: every word token that is a name or keyword use has
            // an entry at its position with its text, and every name/keyword/module/fallback entry has a token.
            var tokenAt: [String: String] = [:]
            let keywordStarts = Set(parsed.keywords.map { $0.range.start.offset })
            let nameStarts = Set(parsed.names.map { $0.range.start.offset })
            for t in tokens where (t.kind == .word || t.kind == .poundKeyword) && (nameStarts.contains(t.range.start.offset) || keywordStarts.contains(t.range.start.offset)) {
                tokenAt["\(t.range.start.line):\(t.range.start.column)"] = t.text
            }
            var entryAt: [String: String] = [:]
            for e in ix.map where ["name", "keyword", "module", "fallback"].contains(e.kind) { entryAt["\(e.gikhLine):\(e.gikhColumn)"] = e.gikhText }
            let matches = tokenAt.count == entryAt.count && tokenAt.allSatisfy { k, v in entryAt[k].map { same($0, v) } ?? false }
            if !matches {
                issues.append(RefIssue(line: 1, column: 1, kind: "index-not-usable", name: "", detail: ""))
                index = nil
            }
        }
        var resolvedSignature: [Int: (DictionaryEntry?, [DictionaryEntry])] = [:]   // group → (entry, candidates)
        func resolve(_ gi: Int) -> (DictionaryEntry?, [DictionaryEntry]) {
            if let r = resolvedSignature[gi] { return r }
            let g = groups[gi]
            var result: (DictionaryEntry?, [DictionaryEntry]) = (nil, [])
            if g.isDeclaration {
                result.0 = entry(namespace: namespace(g.enclosing), yiddish: g.yiddish)
            } else {
                // Candidates by name: same base, call labels a subsequence of the entry's labels.
                let cands = entries.filter {
                    same($0.yiddish.baseName, g.baseText) && align(g.labels.map(\.text), $0.yiddish.argumentLabels ?? []) != nil
                }
                result.1 = cands
                let english = Set(cands.map(\.english.text))
                if english.count == 1 { result.0 = cands.first }
                if result.0 == nil, let ix = index, let b = g.base {
                    let start = tokens[b].range.start
                    if let m = ix.map.first(where: { $0.gikhLine == start.line && $0.gikhColumn == start.column }),
                       let occ = ix.index.occurrence(file: ix.modeCPath, line: m.swiftLine, column: m.swiftColumn),
                       let def = ix.index.definition(usr: occ.usr) {
                        let chain = ix.index.containerNames(of: def)
                        let ns = ([module] + chain.names.reversed().map { plainEnglish($0) }).joined(separator: ".")
                        if let sig = try? Signature(parsing: def.name) { result.0 = entry(namespace: ns, yiddish: sig) }
                    }
                }
            }
            resolvedSignature[gi] = result
            return result
        }

        var out = ""
        var nameAt: [Int: NameUse] = [:]
        for n in parsed.names { nameAt[n.range.start.offset] = n }
        for (ti, t) in tokens.enumerated() {
            switch t.kind {
            case .marker: continue
            case .word:
                guard let n = nameAt[t.range.start.offset] else { out += t.output; continue }
                let (e, ci) = RefAToB.toEnglish(t.text, conv: conv)
                var text = e
                var isAmbiguous = ci.contains { if case .ambiguous = $0 { return true } else { return false } }
                do {
                    var byName: [String] = []
                    func add(_ x: String) { if !byName.contains(x) { byName.append(x) } }
                    for en in entries {
                        let ns = en.namespace.path
                        switch n.role {
                        case .attribute, .macro: if ns == "#macro", same(en.yiddish.baseName, t.text) { add(en.english.baseName) }
                        case .module: if ns == "#module", same(en.yiddish.baseName, t.text) { add(en.english.baseName) }
                        case .argumentLabel:
                            if ns.hasPrefix("#") { continue }
                            for (i, l) in (en.yiddish.argumentLabels ?? []).enumerated() where same(l, t.text) { add(en.english.argumentLabels![i]) }
                        default:
                            if ns.hasPrefix("#") { continue }
                            if same(en.yiddish.baseName, t.text) { add(en.english.baseName) }
                        }
                    }
                    if byName.count == 1 {
                        if isAmbiguous {
                            issues.append(RefIssue(line: n.range.start.line, column: n.range.start.column, kind: "resolved", name: t.text, detail: "by name → " + byName[0]))
                        }
                        text = byName[0]; isAmbiguous = false
                    }
                }
                if isAmbiguous {
                    var done = false
                    if let gi = groupOfToken[ti] {
                        let g = groups[gi]
                        let (hit, cands) = resolve(gi)
                        if let hit {
                            if g.base == ti { text = hit.english.baseName; done = true }
                            else if let k = g.labels.firstIndex(where: { $0.token == ti }),
                                    let pos = align(g.labels.map(\.text), hit.yiddish.argumentLabels ?? []) {
                                text = hit.english.argumentLabels![pos[k]]; done = true
                            }
                            if done {
                                issues.append(RefIssue(line: n.range.start.line, column: n.range.start.column, kind: "resolved", name: t.text, detail: "\(hit.namespace).\(hit.english.text)"))
                            }
                        }
                        if !done {
                            let names = cands.map { "\($0.english.text) (\($0.namespace))" }
                            // Best effort: the first candidate's word at this place.
                            if let first = cands.first {
                                if g.base == ti { text = first.english.baseName }
                                else if let k = g.labels.firstIndex(where: { $0.token == ti }),
                                        let pos = align(g.labels.map(\.text), first.yiddish.argumentLabels ?? []) {
                                    text = first.english.argumentLabels![pos[k]]
                                }
                            }
                            issues.append(RefIssue(line: n.range.start.line, column: n.range.start.column, kind: "ambiguous", name: t.text,
                                                   detail: "in \(g.yiddish.text): " + names.joined(separator: ", ") + "; wrote \(text)"))
                            done = true
                        }
                    }
                    if !done {
                        issues.append(RefIssue(line: n.range.start.line, column: n.range.start.column, kind: "ambiguous", name: t.text, detail: "no group"))
                    }
                }
                out += text
            default:
                out += t.output
            }
        }
        return RefAToB.BToA(output: out, issues: issues, names: parsed.names.count)
    }
}
