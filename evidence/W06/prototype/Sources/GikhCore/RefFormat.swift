// Reference implementation of docs/fmt-and-verify.md (W05 design scratch; not repository code).

import Foundation

public struct RefProblem: CustomStringConvertible {
    public var line: Int
    public var column: Int
    public var offset: Int
    public var order: Int
    public var message: String
    public var description: String { "\(line):\(column): \(message)" }
}

public struct RefSpellings {
    public var officialByVariant: [[Unicode.Scalar]: String] = [:]
    public init(lexicon: Lexicon?) {
        guard let lexicon else { return }
        for e in lexicon.entries {
            for v in e.variants where officialByVariant[Array(v.unicodeScalars)] == nil {
                officialByVariant[Array(v.unicodeScalars)] = e.yiddish
            }
        }
    }
}

public enum RefFormat {

    static let emptyTable = try! KeywordTable(rows: [])

    static func str<S: Sequence>(_ s: S) -> String where S.Element == Unicode.Scalar {
        var v = String.UnicodeScalarView(); v.append(contentsOf: s); return String(v)
    }

    public static func markerName(_ s: Unicode.Scalar) -> String {
        switch s.value {
        case 0x200F: return "RLM"
        case 0x2066: return "LRI"
        case 0x2067: return "RLI"
        case 0x2068: return "FSI"
        case 0x2069: return "PDI"
        default: return String(format: "U+%04X", s.value)
        }
    }

    static func hex(_ s: Unicode.Scalar) -> String { String(format: "U+%04X", s.value) }

    // MARK: Step 1. Repair: BOM and markers inside tokens.

    public struct Repaired {
        public var scalars: [Unicode.Scalar]
        public var original: [Int]          // index in repaired -> index in input (count+1 entries)
        public var problems: [RefProblem]
        public var lexed: LexedModeB
    }

    public static func repair(_ text: String) throws(ModeBError) -> Repaired {
        let input = Array(text.unicodeScalars)
        let inputPositions = ModeBCharacters.positions(input)
        var scalars = input
        var original = Array(0...input.count)
        var problems: [RefProblem] = []
        let lexer = ModeBLexer(keywords: emptyTable)
        while true {
            do {
                let lexed = try lexer.lex(str(scalars))
                return Repaired(scalars: scalars, original: original, problems: problems, lexed: lexed)
            } catch {
                guard case .markerInsideToken(let marker, let position) = error else {
                    throw remap(error, original: original, positions: inputPositions)
                }
                let o = original[position.offset]
                let p = inputPositions[o]
                problems.append(RefProblem(line: p.line, column: p.column, offset: o, order: 1,
                    message: "bidi marker \(markerName(marker)) inside a token"))
                scalars.remove(at: position.offset); original.remove(at: position.offset)
            }
        }
    }

    static func remap(_ e: ModeBError, original: [Int], positions: [TextPosition]) -> ModeBError {
        func m(_ p: TextPosition) -> TextPosition { positions[original[p.offset]] }
        switch e {
        case .markerInsideToken(let s, let p): return .markerInsideToken(marker: s, position: m(p))
        case .forbiddenCharacter(let s, let p): return .forbiddenCharacter(scalar: s, position: m(p))
        case .unexpectedCharacter(let s, let p): return .unexpectedCharacter(scalar: s, position: m(p))
        case .unterminatedString(let p): return .unterminatedString(start: m(p))
        case .unterminatedBlockComment(let p): return .unterminatedBlockComment(start: m(p))
        case .unterminatedRegex(let p): return .unterminatedRegex(start: m(p))
        case .unterminatedBacktick(let p): return .unterminatedBacktick(start: m(p))
        case .backslashInterpolation(let p): return .backslashInterpolation(position: m(p))
        case .unrepresentableSlashParen(let p): return .unrepresentableSlashParen(position: m(p))
        case .slashFormsComment(let p): return .slashFormsComment(position: m(p))
        }
    }

    // MARK: Step 2. Spelling: normalize and rewrite variants in code words.

    /// Returns the new word text and problems (offsets relative to the word start).
    static func spell(_ word: String, spellings: RefSpellings) -> (String, [(Int, Int, String)]) {
        let s = Array(word.unicodeScalars)
        var problems: [(Int, Int, String)] = []   // (scalar index in word, order, message)
        // presentation forms and mark order
        for (i, c) in s.enumerated() where (0xFB1D...0xFB4E).contains(c.value) {
            let d = Array(Orthography.normalize(String(Character(c))).unicodeScalars)
            if d != [c] {
                problems.append((i, 2, "presentation-form letter \(hex(c)) in a name; the stored form is \(d.map(hex).joined(separator: " "))"))
            }
        }
        // mark order: check each run after a Hebrew letter in the decomposed text, but report on input
        var i = 0
        while i < s.count {
            if HebrewText.isLetter(s[i]) {
                var j = i + 1
                while j < s.count, s[j].properties.canonicalCombiningClass.rawValue != 0 { j += 1 }
                let run = s[(i + 1)..<j].map { $0.properties.canonicalCombiningClass.rawValue }
                if run != run.sorted() {
                    problems.append((i, 3, "marks on a letter not in canonical order"))
                }
                i = j
            } else { i += 1 }
        }
        let normalized = Orthography.normalize(word)
        // variants, by exact scalars, on Hebrew words
        let n = Array(normalized.unicodeScalars)
        var normToInput: [Int] = []
        for (i, c) in s.enumerated() { for _ in Orthography.normalize(String(Character(c))).unicodeScalars { normToInput.append(i) } }
        var out = String.UnicodeScalarView()
        var copied = 0
        for r in HebrewText.wordRanges(n) {
            let w = Array(n[r])
            guard let official = spellings.officialByVariant[w] else { continue }
            out.append(contentsOf: n[copied..<r.lowerBound]); out.append(contentsOf: official.unicodeScalars)
            copied = r.upperBound
            problems.append((normToInput[r.lowerBound], 4, "non-official spelling \"\(str(w))\"; the official spelling is \"\(official)\""))
        }
        out.append(contentsOf: n[copied...])
        return (String(out), problems)
    }

    // MARK: Step 3. The annotator.

    static let rtlRanges: [ClosedRange<UInt32>] = [0x0590...0x08FF, 0xFB1D...0xFDFF, 0xFE70...0xFEFF,
                                                   0x10800...0x10FFF, 0x1E800...0x1EFFF]
    public static func isLeftToRight(_ word: String) -> Bool {
        word.unicodeScalars.contains { c in
            c.properties.isAlphabetic && !rtlRanges.contains { $0.contains(c.value) }
        }
    }

    static func containsLineEnd(_ t: String) -> Bool { t.unicodeScalars.contains { $0 == "\n" || $0 == "\r" } }

    /// Annotates a marker-free token stream (markers already dropped).
    public static func annotate(_ tokens: [ModeBToken]) -> String {
        let RLM = "\u{200F}", RLI = "\u{2067}", LRI = "\u{2066}", FSI = "\u{2068}", PDI = "\u{2069}"
        var out = ""
        var atLineStart = true
        var isolateOpen = false
        var depth = 0
        var k = 0
        func openIfNeeded() { if depth == 0 && !isolateOpen { out += RLI; isolateOpen = true } }
        while k < tokens.count {
            let t = tokens[k]
            if depth == 0 && atLineStart {
                out += RLM; atLineStart = false
                if t.kind == .whitespace { out += t.text; k += 1; continue }
            }
            switch t.kind {
            case .newline:
                if depth == 0 && isolateOpen { out += PDI }
                isolateOpen = false
                out += t.text
                if depth == 0 { atLineStart = true }
            case .whitespace:
                let next = k + 1 < tokens.count ? tokens[k + 1] : nil
                if depth == 0 && isolateOpen && (next == nil || next!.kind == .newline) { out += PDI; isolateOpen = false }
                out += t.text
            case .stringOpen:
                openIfNeeded(); out += FSI + t.text; depth += 1
            case .stringClose:
                out += t.text + PDI; depth -= 1
            case .punctuation where (t.text == "#" || t.text == "@") && k + 1 < tokens.count
                && tokens[k + 1].kind == .word && isLeftToRight(tokens[k + 1].text):
                openIfNeeded(); out += LRI + t.text + tokens[k + 1].text + PDI; k += 1
            case .word where isLeftToRight(t.text):
                openIfNeeded(); out += LRI + t.text + PDI
            case .lineComment:
                openIfNeeded(); out += t.text; isolateOpen = false
            case .regex:
                openIfNeeded(); out += LRI + t.text + PDI
                if containsLineEnd(t.text) { isolateOpen = false }
            default:
                let inString = t.kind == .stringText || t.kind == .interpolationOpen || t.kind == .interpolationClose
                if !inString { openIfNeeded() }
                out += t.text
                if containsLineEnd(t.text) { isolateOpen = false }
            }
            k += 1
        }
        if depth == 0 && isolateOpen { out += PDI }
        return out
    }

    // MARK: fmt

    public struct Result {
        public var output: String
        public var problems: [RefProblem]   // repairs and spelling changes, input positions
        public var repaired: Repaired
    }

    /// fmt: rejects a marker inside a token (design doc: fmt rejects a name containing one).
    public static func format(_ text: String, spellings: RefSpellings) throws(ModeBError) -> Result {
        let r = try formatTolerant(text, spellings: spellings)
        if let first = r.repaired.problems.first {
            // re-throw the lexer's own error for the first marker inside a token
            _ = first
            _ = try ModeBLexer(keywords: emptyTable).lex(text)
        }
        return r
    }

    public static func formatTolerant(_ text: String, spellings: RefSpellings) throws(ModeBError) -> Result {
        let r = try repair(text)
        let inputScalars = Array(text.unicodeScalars)
        let inputPositions = ModeBCharacters.positions(inputScalars)
        var problems = r.problems
        var bare: [ModeBToken] = []
        for t in r.lexed.tokens where t.kind != .marker {
            var t = t
            if t.kind == .word {
                let (w, ps) = spell(t.text, spellings: spellings)
                for (idx, order, msg) in ps {
                    // idx >= 0: index in the input word; idx < 0: -(index in normalized word)-1 → word start
                    let local = idx >= 0 ? idx : 0
                    let o = r.original[t.range.start.offset + local]
                    let p = inputPositions[o]
                    problems.append(RefProblem(line: p.line, column: p.column, offset: o, order: order, message: msg))
                }
                t.text = w
            }
            bare.append(t)
        }
        return Result(output: annotate(bare), problems: problems, repaired: r)
    }

    // MARK: verify's fmt-form diagnosis

    public static func diagnose(_ text: String, spellings: RefSpellings) -> [RefProblem] {
        let res: Result
        do { res = try formatTolerant(text, spellings: spellings) } catch {
            let (p, msg) = describe(error)
            return [RefProblem(line: p.line, column: p.column, offset: p.offset, order: 0, message: "cannot be read: " + msg)]
        }
        var problems = res.problems
        let inputScalars = Array(text.unicodeScalars)
        let inputPositions = ModeBCharacters.positions(inputScalars)
        // Marker gaps: compare repaired input with output.
        let outTokens = try! ModeBLexer(keywords: emptyTable).lex(res.output).tokens
        func gaps(_ ts: [ModeBToken]) -> [(markers: [Unicode.Scalar], start: Int?)] {
            var result: [(markers: [Unicode.Scalar], start: Int?)] = [([], nil)]
            for t in ts {
                if t.kind == .marker {
                    if result[result.count - 1].start == nil { result[result.count - 1].start = t.range.start.offset }
                    result[result.count - 1].markers.append(t.text.unicodeScalars.first!)
                } else {
                    result.append(([], nil))
                }
            }
            return result
        }
        let inTokens = res.repaired.lexed.tokens
        let gi = gaps(inTokens), go = gaps(outTokens)
        precondition(gi.count == go.count, "token structure changed")
        let nonMarker = inTokens.filter { $0.kind != .marker }
        let anyInputMarker = inTokens.contains { $0.kind == .marker }
        let anyOutputMarker = outTokens.contains { $0.kind == .marker }
        if !anyInputMarker && anyOutputMarker {
            problems.append(RefProblem(line: 1, column: 1, offset: 0, order: 5, message: "not formatted: the file has no bidi markers"))
        } else {
            var reportedLines = Set<Int>()
            for g in 0..<gi.count where gi[g].markers != go[g].markers {
                let repairedOffset = gi[g].start ?? (g < nonMarker.count ? nonMarker[g].range.start.offset : res.repaired.scalars.count)
                let o = res.repaired.original[repairedOffset]
                let p = inputPositions[o]
                if reportedLines.contains(p.line) { continue }
                reportedLines.insert(p.line)
                func names(_ m: [Unicode.Scalar]) -> String { m.isEmpty ? "none" : m.map { "⟨" + markerName($0) + "⟩" }.joined() }
                problems.append(RefProblem(line: p.line, column: p.column, offset: o, order: 6,
                    message: "bidi markers here are \(names(gi[g].markers)); gikh fmt writes \(names(go[g].markers))"))
            }
        }
        return problems.sorted { ($0.offset, $0.order) < ($1.offset, $1.order) }
    }

    public static func describe(_ e: ModeBError) -> (TextPosition, String) {
        switch e {
        case .markerInsideToken(let s, let p): return (p, "bidi marker \(markerName(s)) inside a token")
        case .forbiddenCharacter(let s, let p): return (p, "invisible character \(hex(s)) in code")
        case .unexpectedCharacter(let s, let p): return (p, "unexpected character \(hex(s)) in code")
        case .unterminatedString(let p): return (p, "unterminated string literal")
        case .unterminatedBlockComment(let p): return (p, "unterminated block comment")
        case .unterminatedRegex(let p): return (p, "unterminated regex literal")
        case .unterminatedBacktick(let p): return (p, "unterminated backticked name")
        case .backslashInterpolation(let p): return (p, "\\( in a string; Mode B writes interpolation as /(")
        case .unrepresentableSlashParen(let p): return (p, "/( in string text cannot be written in Mode B")
        case .slashFormsComment(let p): return (p, "operator would form a comment delimiter in Mode C")
        }
    }
}
