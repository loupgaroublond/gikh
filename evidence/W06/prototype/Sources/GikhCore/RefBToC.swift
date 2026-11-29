// Reference B→C (docs/b-to-c.md) and C→B (docs/fmt-and-verify.md), W05 design scratch.

import Foundation
import SwiftParser
import SwiftSyntax

public struct RefFallback { public var proto: String; public var member: String; public var english: String
    public init(_ p: String, _ m: String, _ e: String) { proto = p; member = m; english = e } }

public struct RefEntry: Equatable {
    public var kind: String; public var swiftLine: Int; public var swiftColumn: Int
    public var gikhLine: Int; public var gikhColumn: Int; public var swiftText: String; public var gikhText: String
    public var line: String { "\(swiftLine)\t\(swiftColumn)\t\(gikhLine)\t\(gikhColumn)\t\(kind)\t\(swiftText)\t\(gikhText)" }
}

public enum RefTranspile {

    static func same(_ a: String, _ b: String) -> Bool { a.unicodeScalars.elementsEqual(b.unicodeScalars) }

    public static func compiledModule(_ n: String) -> String {
        var v = String.UnicodeScalarView()
        for s in n.unicodeScalars { v.append([0x05F4, 0x05BE, 0x05F3].contains(s.value) ? "_" : s) }
        return String(v)
    }

    public enum Err: Error { case lexer(ModeBError), sourceLocation(TextPosition), mapMismatch(Int, Int), header }

    public static func bToC(_ b: String, gikhPath: String, keywords: KeywordTable, fallbacks: [RefFallback]) throws -> (String, [RefEntry]) {
        let parsed: ParsedModeB
        do { parsed = try ModeBParser.parse(b, keywords: keywords) } catch { throw Err.lexer(error) }
        let tokens = parsed.lexed.tokens
        let keywordUse = Set(parsed.keywords.map { $0.range.start.offset })
        var nameRole: [Int: NameUse] = [:]
        for n in parsed.names { nameRole[n.range.start.offset] = n }
        var wordAt: [Int: Int] = [:]   // output utf8 start -> token index
        for (i, t) in tokens.enumerated() where t.kind == .word { wordAt[t.outputUTF8Range.lowerBound] = i }
        let tree = Parser.parse(source: parsed.lexed.output)
        func idx(_ tok: TokenSyntax) -> Int? { wordAt[tok.positionAfterSkippingLeadingTrivia.utf8Offset] }

        var moduleTokens = Set<Int>()
        var fallbackTokens: [Int: String] = [:]
        var imported: [[Unicode.Scalar]] = []
        for tok in tree.tokens(viewMode: .sourceAccurate) {
            if tok.keyPathInParent == \ImportPathComponentSyntax.name,
               let comp = tok.parent?.as(ImportPathComponentSyntax.self),
               comp.parent?.as(ImportPathComponentListSyntax.self)?.first?.id == comp.id, let i = idx(tok) {
                moduleTokens.insert(i); imported.append(Array(tokens[i].text.unicodeScalars))
            }
        }
        for tok in tree.tokens(viewMode: .sourceAccurate) {
            guard let i = idx(tok), imported.contains(Array(tokens[i].text.unicodeScalars)) else { continue }
            if tok.keyPathInParent == \DeclReferenceExprSyntax.baseName, let ref = tok.parent?.as(DeclReferenceExprSyntax.self),
               ref.argumentNames == nil, ref.keyPathInParent == \MemberAccessExprSyntax.base { moduleTokens.insert(i) }
            if tok.keyPathInParent == \IdentifierTypeSyntax.name, let it = tok.parent?.as(IdentifierTypeSyntax.self),
               it.genericArgumentClause == nil, it.keyPathInParent == \MemberTypeSyntax.baseType { moduleTokens.insert(i) }
        }
        // Fallbacks
        final class V: SyntaxVisitor {
            var groups: [(inherited: [String], members: MemberBlockSyntax)] = []
            func add(_ c: InheritanceClauseSyntax?, _ m: MemberBlockSyntax) {
                guard let c else { return }
                let names = c.inheritedTypes.compactMap { t -> String? in
                    if let i = t.type.as(IdentifierTypeSyntax.self) { return i.name.text }
                    if let m = t.type.as(MemberTypeSyntax.self) { return m.name.text }
                    return nil }
                groups.append((names, m))
            }
            override func visit(_ n: StructDeclSyntax) -> SyntaxVisitorContinueKind { add(n.inheritanceClause, n.memberBlock); return .visitChildren }
            override func visit(_ n: ClassDeclSyntax) -> SyntaxVisitorContinueKind { add(n.inheritanceClause, n.memberBlock); return .visitChildren }
            override func visit(_ n: EnumDeclSyntax) -> SyntaxVisitorContinueKind { add(n.inheritanceClause, n.memberBlock); return .visitChildren }
            override func visit(_ n: ActorDeclSyntax) -> SyntaxVisitorContinueKind { add(n.inheritanceClause, n.memberBlock); return .visitChildren }
            override func visit(_ n: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind { add(n.inheritanceClause, n.memberBlock); return .visitChildren }
        }
        let v = V(viewMode: .sourceAccurate); v.walk(tree)
        func memberNames(_ items: MemberBlockItemListSyntax) -> [TokenSyntax] {
            var r: [TokenSyntax] = []
            for item in items {
                if let vd = item.decl.as(VariableDeclSyntax.self) {
                    for b in vd.bindings { if let p = b.pattern.as(IdentifierPatternSyntax.self) { r.append(p.identifier) } }
                } else if let f = item.decl.as(FunctionDeclSyntax.self) { r.append(f.name) }
                else if let ic = item.decl.as(IfConfigDeclSyntax.self) {
                    for cl in ic.clauses { if case .decls(let d)? = cl.elements { r += memberNames(d) } }
                }
            }
            return r
        }
        for g in v.groups {
            for f in fallbacks where g.inherited.contains(where: { same($0, f.proto) }) {
                for name in memberNames(g.members.members) where same(name.text, f.member) {
                    if let i = idx(name) { fallbackTokens[i] = f.english }
                }
            }
        }
        // Write
        var out = ""
        var header = "#sourceLocation(file: \""
        for s in gikhPath.unicodeScalars { header += s == "\\" ? "\\\\" : s == "\"" ? "\\\"" : String(Character(s)) }
        header += "\", line: 1)\n"
        out = header
        var line = 2, col = 1
        var entries: [RefEntry] = []
        func advance(_ text: String) {
            let sc = Array(text.unicodeScalars)
            for (j, s) in sc.enumerated() {
                if s == "\n" { if j > 0 && sc[j-1] == "\r" { } else { line += 1; col = 1 } }
                else if s == "\r" { line += 1; col = 1 } else { col += UTF8.width(s) }
            }
        }
        for (i, t) in tokens.enumerated() {
            var text: String; var kind: String?
            switch t.kind {
            case .marker: text = ""; kind = nil
            case .whitespace, .newline: text = t.text; kind = nil
            case .poundKeyword:
                if t.keywordSpelling == "#sourceLocation" { throw Err.sourceLocation(t.range.start) }
                text = t.output; kind = "keyword"
            case .word:
                if keywordUse.contains(t.range.start.offset) { text = t.output; kind = "keyword" }
                else if let e = fallbackTokens[i] { text = e; kind = "fallback" }
                else if moduleTokens.contains(i), !same(compiledModule(t.text), t.text) { text = compiledModule(t.text); kind = "module" }
                else if let n = nameRole[t.range.start.offset], n.role == .member, let k = n.keywordSpelling, k == "Type" || k == "Protocol" { text = k; kind = "keyword" }
                else { text = t.text; kind = "name" }
            default: text = t.output; kind = "text"
            }
            if let kind { entries.append(RefEntry(kind: kind, swiftLine: line, swiftColumn: col, gikhLine: t.range.start.line, gikhColumn: t.range.start.column, swiftText: text, gikhText: t.text)) }
            out += text; advance(text)
        }
        return (out, entries)
    }

    /// C→B: Mode C text + its map's module and fallback entries + the keyword table → Mode B without markers.
    public static func cToB(_ c: String, entries: [RefEntry], keywords: KeywordTable) throws -> String {
        let cs = Array(c.unicodeScalars)
        guard let nl = cs.firstIndex(of: "\n"), RefFormat.str(cs[0..<nl]).hasPrefix("#sourceLocation(file: ") else { throw Err.header }
        let body = RefFormat.str(cs[(nl + 1)...])
        let flipped: [Unicode.Scalar]
        do { flipped = Array(try SlashFlip.toModeB(body).unicodeScalars) } catch { throw Err.lexer(error) }
        precondition(flipped.count == cs.count - nl - 1)
        // utf8 offset in c -> scalar offset in c
        var scalarAtUTF8: [Int: Int] = [:]
        var u = 0
        for (k, s) in cs.enumerated() { scalarAtUTF8[u] = k; u += UTF8.width(s) }
        scalarAtUTF8[u] = cs.count
        let positions = ModeBCharacters.positions(cs)
        let restore = entries.filter { $0.kind == "module" || $0.kind == "fallback" }
        var used = Set<Int>()
        var replacements: [(Int, Int, String)] = []   // scalar range in c, text
        let tree = Parser.parse(source: c)
        for tok in tree.tokens(viewMode: .sourceAccurate) {
            let start = scalarAtUTF8[tok.positionAfterSkippingLeadingTrivia.utf8Offset]!
            let p = positions[start]
            if p.line < 2 { continue }
            // byte column
            var lineStart = start; while lineStart > 0 && cs[lineStart - 1] != "\n" && cs[lineStart - 1] != "\r" { lineStart -= 1 }
            var byteCol = 1; for k in lineStart..<start { byteCol += UTF8.width(cs[k]) }
            let text = tok.text
            let end = start + text.unicodeScalars.count
            if let ei = restore.firstIndex(where: { $0.swiftLine == p.line && $0.swiftColumn == byteCol }) {
                guard same(restore[ei].swiftText, text) else { throw Err.mapMismatch(p.line, byteCol) }
                used.insert(ei); replacements.append((start, end, restore[ei].gikhText)); continue
            }
            var isKeyword = false
            switch tok.tokenKind {
            case .keyword: isKeyword = true
            case .identifier:
                if (text == "Type" || text == "Protocol"), tok.parent?.keyPathInParent == \MemberAccessExprSyntax.declName { isKeyword = true }
            default: if text.hasPrefix("#") { isKeyword = true }
            }
            if isKeyword, let y = keywords.yiddish(forEnglish: text) { replacements.append((start, end, y)) }
        }
        if used.count != restore.count { throw Err.mapMismatch(0, 0) }
        var result = String.UnicodeScalarView()
        var k = nl + 1
        for (s, e, y) in replacements.sorted(by: { $0.0 < $1.0 }) {
            result.append(contentsOf: flipped[(k - nl - 1)..<(s - nl - 1)]); result.append(contentsOf: y.unicodeScalars); k = e
        }
        result.append(contentsOf: flipped[(k - nl - 1)...])
        return String(result)
    }
}
