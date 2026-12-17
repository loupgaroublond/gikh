// C→B: Mode C (as B→C wrote it, with its source map) back to Mode B in fmt form.
// Specification: docs/fmt-and-verify.md ("C→B and the round trip"). Tests: docs/w05-test-plan.md.

import SwiftParser
import SwiftSyntax

public enum CToBError: Error, Hashable, Sendable {
    /// The first line is not `BToC.sourceLocationDirective(gikhPath: sourceMap.gikhPath)`.
    case headerMismatch
    /// `SlashFlip.toModeB` refused the body.
    case slashes(ModeBError)
    /// A `module` or `fallback` entry, or the entry of an inserted token, whose position holds no
    /// Mode C token with its `swiftText`, or that no token used.
    case sourceMapMismatch(SourceMapEntry)
}

public enum CToB {

    /// Mode C → Mode B (docs/fmt-and-verify.md §5.3):
    ///
    /// 1. drop the header line (it must match the map's `gikhPath`);
    /// 2. `SlashFlip.toModeB` on the rest;
    /// 3. with swift-syntax (internally): a token at the position of a `module` or `fallback` map
    ///    entry is written as its `gikhText`; a token at the position of an entry with an empty
    ///    `gikhText` (a token B→C inserted) is removed with the one space B→C wrote beside it (an
///    inserted entry of kind `text` may span several tokens, task 0214: they are removed with it,
///    and no space); a keyword token whose text is a row's `english` as
    ///    that row's `yiddish`; an identifier `Type`/`Protocol` that is a member access's name as
    ///    the table's Yiddish for it; an identifier that is a declaration modifier's detail
    ///    (`private(set)`) and is a row's `english`, as that row's `yiddish`; every other token as
    ///    it is. No other map entry is read;
    /// 4. `ModeBFormatter.format(_, spellings: .none)`.
    ///
    /// For every build-form text `y` that B→C accepts, `transpile` of B→C's output gives `y` byte
    /// for byte.
    public static func transpile(
        _ modeC: String, sourceMap: SourceMap, keywords: KeywordTable
    ) throws(CToBError) -> String {
        let scalars = Array(modeC.unicodeScalars)

        // 1. The header.
        let header = Array(BToC.sourceLocationDirective(gikhPath: sourceMap.gikhPath).unicodeScalars)
        guard scalars.starts(with: header) else { throw .headerMismatch }
        let body = HebrewText.string(scalars[header.count...])

        // 2. Slashes. The flip maps scalars one to one, so body offsets stay valid.
        let flipped: [Unicode.Scalar]
        do {
            flipped = Array(try SlashFlip.toModeB(body).unicodeScalars)
        } catch {
            throw .slashes(error)
        }

        // 3. Tokens to restore.
        let replacements = try self.replacements(in: modeC, scalars: scalars, sourceMap: sourceMap, keywords: keywords)

        // 4. Apply them to the flipped body.
        var result = String.UnicodeScalarView()
        var copied = 0
        for replacement in replacements {
            let start = replacement.range.lowerBound - header.count
            result.append(contentsOf: flipped[copied..<start])
            result.append(contentsOf: replacement.text.unicodeScalars)
            copied = replacement.range.upperBound - header.count
        }
        result.append(contentsOf: flipped[copied...])

        // 5. Normalization (a no-op on text that came from build form) and the annotator.
        do {
            return try ModeBFormatter.format(String(result), spellings: .none).text
        } catch {
            // B→C's output always flips back to text the lexer reads; anything else is Mode C that
            // B→C did not write. Reported with the slash errors, the other text-level refusal.
            throw .slashes(error)
        }
    }

    private struct Replacement {
        /// Scalar offsets in the Mode C text.
        var range: Range<Int>
        var text: String
    }

    /// Every token of lines 2 and later to write in Yiddish, in text order.
    private static func replacements(
        in modeC: String, scalars: [Unicode.Scalar], sourceMap: SourceMap, keywords: KeywordTable
    ) throws(CToBError) -> [Replacement] {
        let positions = ModeBCharacters.positions(scalars)
        // UTF-8 offset → scalar offset, and the UTF-8 offset where each line starts.
        var scalarAtUTF8: [Int: Int] = [:]
        var lineStartUTF8: [Int: Int] = [:]
        for position in positions {
            scalarAtUTF8[position.utf8Offset] = position.offset
            if position.column == 1, lineStartUTF8[position.line] == nil { lineStartUTF8[position.line] = position.utf8Offset }
        }

        // Restored: `module` and `fallback` entries, and every token B→C inserted (an entry of any
        // kind with an empty `gikhText`, docs/b-to-c.md §5.1a).
        let restored = sourceMap.entries.enumerated().filter {
            $0.element.kind == .module || $0.element.kind == .fallback || $0.element.gikhText.isEmpty
        }
        var entryAt: [LineColumn: Int] = [:]
        for (index, entry) in restored where entryAt[LineColumn(line: entry.swiftLine, column: entry.swiftColumn)] == nil {
            entryAt[LineColumn(line: entry.swiftLine, column: entry.swiftColumn)] = index
        }
        var used = Set<Int>()

        var result: [Replacement] = []
        let tokens = Array(Parser.parse(source: modeC).tokens(viewMode: .sourceAccurate))
        var k = 0
        while k < tokens.count {
            let token = tokens[k]
            defer { k += 1 }
            guard let start = scalarAtUTF8[token.positionAfterSkippingLeadingTrivia.utf8Offset] else { continue }
            let position = positions[start]
            guard position.line > BToC.headerLineCount else { continue }
            let text = token.text
            let end = start + text.unicodeScalars.count

            // 3.1 A module or fallback entry at this position.
            let column = position.utf8Offset - (lineStartUTF8[position.line] ?? position.utf8Offset) + 1
            if let index = entryAt[LineColumn(line: position.line, column: column)] {
                let entry = sourceMap.entries[index]
                var stop = end
                if !HebrewText.sameScalars(entry.swiftText, text) {
                    // An inserted text of several tokens (task 0214: a model's forwarder or alias):
                    // its whole text stands at the entry's position; the tokens inside it go with it.
                    let inserted = Array(entry.swiftText.unicodeScalars)
                    guard entry.gikhText.isEmpty, inserted.count > text.unicodeScalars.count,
                        start + inserted.count <= scalars.count, scalars[start..<(start + inserted.count)].elementsEqual(inserted)
                    else { throw .sourceMapMismatch(entry) }
                    stop = start + inserted.count
                    while k + 1 < tokens.count,
                        let next = scalarAtUTF8[tokens[k + 1].positionAfterSkippingLeadingTrivia.utf8Offset], next < stop
                    {
                        k += 1
                    }
                }
                used.insert(index)
                var range = start..<stop
                if entry.gikhText.isEmpty, entry.kind == .fallback, stop > end, start >= 2, scalars[start - 2] == ";",
                    scalars[start - 1] == " "
                {
                    // Task 0183 (D-0139): an initializer's English-labelled twin, written after `; `
                    // on the declaration's closing line; removed whole with its separator.
                    result.append(Replacement(range: (start - 2)..<stop, text: ""))
                    continue
                }
                if entry.gikhText.isEmpty {
                    // An inserted token goes with the one space B→C wrote beside it: after an
                    // inserted label, before an inserted keyword or name; none beside `(` and `)`.
                    switch entry.kind {
                    case .fallback:
                        if stop < scalars.count, scalars[stop] == " " { range = start..<(stop + 1) }
                    case .keyword, .name:
                        let floor = result.last?.range.upperBound ?? 0
                        if start > floor, scalars[start - 1] == " " { range = (start - 1)..<stop }
                    case .module, .text:
                        break
                    }
                }
                result.append(Replacement(range: range, text: entry.gikhText))
                continue
            }

            // 3.2 A keyword token, or `#` written directly before a word (`#selector`), whose
            // English is a row of the table.
            if case .pound = token.tokenKind, token.trailingTriviaLength.utf8Length == 0, k + 1 < tokens.count,
                tokens[k + 1].leadingTriviaLength.utf8Length == 0, isWord(tokens[k + 1]),
                let yiddish = keywords.yiddish(forEnglish: "#" + tokens[k + 1].text)
            {
                result.append(Replacement(range: start..<(end + tokens[k + 1].text.unicodeScalars.count), text: yiddish))
                k += 1
                continue
            }
            if isKeywordToken(token) || isMetatypeMember(token) || isModifierDetail(token), let yiddish = keywords.yiddish(forEnglish: text) {
                result.append(Replacement(range: start..<end, text: yiddish))
            }
        }

        if let unused = restored.first(where: { !used.contains($0.offset) }) {
            throw .sourceMapMismatch(unused.element)
        }
        return result
    }

    private static func isWord(_ token: TokenSyntax) -> Bool {
        switch token.tokenKind {
        case .identifier, .keyword: return true
        default: return false
        }
    }

    /// A keyword token: `TokenKind.keyword`, or one of the `#` keyword tokens.
    private static func isKeywordToken(_ token: TokenSyntax) -> Bool {
        switch token.tokenKind {
        case .keyword, .poundIf, .poundElse, .poundElseif, .poundEndif, .poundAvailable, .poundUnavailable,
            .poundSourceLocation:
            return true
        default:
            return false
        }
    }

    /// An identifier that is the detail of a declaration modifier (`set` in `private(set)`,
    /// `unsafe` in `nonisolated(unsafe)`): BC §3.4a reversed.
    private static func isModifierDetail(_ token: TokenSyntax) -> Bool {
        guard case .identifier = token.tokenKind else { return false }
        return token.keyPathInParent == \DeclModifierDetailSyntax.detail
    }

    /// An identifier `Type` or `Protocol` that is the name of a member access (BC §3.4 reversed).
    private static func isMetatypeMember(_ token: TokenSyntax) -> Bool {
        guard case .identifier = token.tokenKind, token.text == "Type" || token.text == "Protocol" else { return false }
        return token.parent?.keyPathInParent == \MemberAccessExprSyntax.declName
    }
}
