// Internal: the Mode B state machine (docs/mode-b-lexer.md §4), shared by ModeBLexer.lex and
// SlashFlip.toModeC.

private typealias C = ModeBCharacters

struct ModeBLexerCore {

    enum Mode {
        /// The lexer: keywords converted, markers removed and checked, every scalar validated.
        case lex(KeywordTable)
        /// `SlashFlip.toModeC`: slashes only. Markers and every other scalar are copied unchecked.
        case flip
    }

    let mode: Mode
    let s: [Unicode.Scalar]
    let positions: [TextPosition]
    private(set) var tokens: [ModeBToken] = []
    private(set) var output = String.UnicodeScalarView()
    private var outputUTF8 = 0
    private var i = 0

    /// `gikh fmt` only (D-0146 item 1): an invisible format character inside a name (a marker or a
    /// forbidden character with a scalar of the same word on each side, or anywhere between the
    /// backticks of a backticked word) is not an error; its offset is recorded in ``nameRepairs``
    /// and the word is lexed as if it were not there. The caller deletes those scalars and lexes
    /// again: the tokens of this run still hold them.
    let repairingNames: Bool
    private(set) var nameRepairs: [Int] = []

    init(text: String, mode: Mode, repairingNames: Bool = false) {
        self.repairingNames = repairingNames
        self.mode = mode
        self.s = Array(text.unicodeScalars)
        self.positions = C.positions(s)
    }

    private var isLexing: Bool {
        if case .lex = mode { return true }
        return false
    }

    private var keywords: KeywordTable? {
        if case .lex(let table) = mode { return table }
        return nil
    }

    // MARK: Driving

    mutating func run() throws(ModeBError) {
        let stoppedAtClose = try lexCode(inInterpolation: false)
        assert(!stoppedAtClose && i == s.count)
    }

    // MARK: Helpers

    private func at(_ k: Int) -> Unicode.Scalar? { k < s.count ? s[k] : nil }

    private func at(_ k: Int, is scalar: Unicode.Scalar) -> Bool { k < s.count && s[k] == scalar }

    /// The first index ≥ k that is not a marker (in flip mode, markers are ordinary scalars: k).
    private func skipMarkers(_ k: Int) -> Int {
        guard isLexing else { return k }
        var m = k
        while m < s.count, C.isMarker(s[m]) { m += 1 }
        return m
    }

    /// True if the scalars from `k` on match `predicates` one after the other, looking past
    /// markers. A match across a marker would join scalars into one token: §4.1's error, at the
    /// first skipped marker.
    private func follows(_ k: Int, _ predicates: [(Unicode.Scalar) -> Bool]) throws(ModeBError) -> Bool {
        var next = k
        var firstMarker: Int?
        for predicate in predicates {
            let m = skipMarkers(next)
            if m > next, firstMarker == nil { firstMarker = next }
            guard m < s.count, predicate(s[m]) else { return false }
            next = m + 1
        }
        if let marker = firstMarker {
            throw .markerInsideToken(marker: s[marker], position: positions[marker])
        }
        return true
    }

    private func follows(_ k: Int, _ predicate: @escaping (Unicode.Scalar) -> Bool) throws(ModeBError) -> Bool {
        try follows(k, [predicate])
    }

    private static func scalar(_ wanted: Unicode.Scalar) -> (Unicode.Scalar) -> Bool { { $0 == wanted } }

    private func string(_ range: Range<Int>) -> String {
        var view = String.UnicodeScalarView()
        view.append(contentsOf: s[range])
        return String(view)
    }

    private mutating func emit(
        _ kind: ModeBTokenKind, _ range: Range<Int>, output out: String? = nil, keyword: String? = nil
    ) {
        let text = string(range)
        let produced = out ?? text
        let length = produced.utf8.count
        tokens.append(
            ModeBToken(
                kind: kind, text: text, output: produced,
                range: TextRange(start: positions[range.lowerBound], end: positions[range.upperBound]),
                outputUTF8Range: outputUTF8..<(outputUTF8 + length), keywordSpelling: keyword))
        output.append(contentsOf: produced.unicodeScalars)
        outputUTF8 += length
    }

    /// Exactly `n` `#`s at k: n of them, and no further `#` (a closing delimiter, §4.3, §4.4).
    private func exactHashes(_ n: Int, at k: Int) -> Bool {
        hashes(n, at: k) && !at(k + n, is: "#")
    }

    private func countHashes(from k: Int) -> Int {
        var n = 0
        while at(k + n, is: "#") { n += 1 }
        return n
    }

    /// `n` `#`s at k.
    private func hashes(_ n: Int, at k: Int) -> Bool {
        guard k + n <= s.count else { return false }
        for j in k..<(k + n) where s[j] != "#" { return false }
        return true
    }

    // MARK: Code state (§4.2)

    /// Lexes code until the end of the text, or, inside an interpolation, until the `)` at depth
    /// 0 (not consumed; returns true). Returns false at the end of the text.
    private mutating func lexCode(inInterpolation: Bool) throws(ModeBError) -> Bool {
        var depth = 0
        while i < s.count {
            let c = s[i]
            // 1. Markers.
            if C.isMarker(c) {
                emit(.marker, i..<(i + 1), output: isLexing ? "" : nil)
                i += 1
                continue
            }
            // 2. Other invisible formatting characters.
            if C.isForbidden(c) {
                if isLexing { throw .forbiddenCharacter(scalar: c, position: positions[i]) }
                emit(.punctuation, i..<(i + 1))
                i += 1
                continue
            }
            // 3. Whitespace.
            if C.isWhitespace(c) {
                var j = i + 1
                while j < s.count, C.isWhitespace(s[j]) { j += 1 }
                emit(.whitespace, i..<j)
                i = j
                continue
            }
            // 4. Line ends.
            if c == "\r" {
                let j = at(i + 1, is: "\n") ? i + 2 : i + 1
                emit(.newline, i..<j)
                i = j
                continue
            }
            if c == "\n" {
                emit(.newline, i..<(i + 1))
                i += 1
                continue
            }
            if c == "/" {
                // 5. Line comment.
                if try follows(i + 1, Self.scalar("/")) {
                    var j = i + 2
                    while j < s.count, !C.isLineEnd(s[j]) { j += 1 }
                    emit(.lineComment, i..<j)
                    i = j
                    continue
                }
                // 6. Block comment.
                if try follows(i + 1, Self.scalar("*")) {
                    try lexBlockComment()
                    continue
                }
                // 7. Key-path slash.
                emit(.keyPathSlash, i..<(i + 1), output: "\\")
                i += 1
                continue
            }
            if c == "#" || c == "\"" {
                try lexHash()
                continue
            }
            // 12. Backticked word.
            if c == "`" {
                try lexBacktick()
                continue
            }
            // 13. Word.
            var startsWord = C.isWordStart(c)
            if !startsWord, c == "$" { startsWord = try follows(i + 1, C.isWordScalar) }
            if startsWord {
                let end = try wordEnd(from: i + 1)
                emitWord(i..<end, backticked: false)
                i = end
                continue
            }
            // 14. Number.
            if C.isDigit(c) {
                try lexNumber()
                continue
            }
            // 15. Dot operator.
            if c == ".", try follows(i + 1, { $0 == "." || C.isOperatorScalar($0) }) {
                var j = i + 2
                while try follows(j, { $0 == "." || C.isOperatorScalar($0) }) { j += 1 }
                try emitOperator(i..<j)
                i = j
                continue
            }
            // 16. Operator.
            if C.isOperatorHead(c) {
                var j = i + 1
                while try follows(j, C.isOperatorScalar) { j += 1 }
                try emitOperator(i..<j)
                i = j
                continue
            }
            // 17. Punctuation.
            if C.isPunctuation(c) {
                if inInterpolation {
                    if c == "(" {
                        depth += 1
                    } else if c == ")" {
                        if depth == 0 { return true }
                        depth -= 1
                    }
                }
                emit(.punctuation, i..<(i + 1))
                i += 1
                continue
            }
            // 18. Anything else.
            if isLexing { throw .unexpectedCharacter(scalar: c, position: positions[i]) }
            emit(.punctuation, i..<(i + 1))
            i += 1
        }
        return false
    }

    /// The end of a word whose scalars so far end just before `k`. `$` continues a word, as in
    /// Swift (`a$b`); it starts one only before a word scalar (rule 13).
    private mutating func wordEnd(from k: Int) throws(ModeBError) -> Int {
        var j = k
        if repairingNames {
            while true {
                var m = j
                while m < s.count, C.isMarker(s[m]) || C.isForbidden(s[m]) { m += 1 }
                guard m < s.count, C.isWordScalar(s[m]) || s[m] == "$" else { break }
                nameRepairs.append(contentsOf: j..<m)
                j = m + 1
            }
            return j
        }
        while try follows(j, { C.isWordScalar($0) || $0 == "$" }) { j += 1 }
        return j
    }

    private mutating func emitWord(_ range: Range<Int>, backticked: Bool) {
        let inner = backticked ? (range.lowerBound + 1)..<(range.upperBound - 1) : range
        if let table = keywords, let row = table.row(forYiddishScalars: Array(s[inner])),
            row.english.unicodeScalars.first != "#"
        {
            emit(.word, range, output: backticked ? "`" + row.english + "`" : row.english, keyword: row.english)
        } else {
            emit(.word, range)
        }
    }

    private mutating func emitOperator(_ range: Range<Int>) throws(ModeBError) {
        var flipped = String.UnicodeScalarView()
        for scalar in s[range] { flipped.append(scalar == "\\" ? "/" : scalar) }
        let out = Array(flipped)
        var formsComment = false
        for j in 0..<max(0, out.count - 1) {
            let pair = (out[j], out[j + 1])
            if pair == ("/", "/") || pair == ("/", "*") || pair == ("*", "/") { formsComment = true }
        }
        if out.last == "/" {
            let m = skipMarkers(range.upperBound)
            if at(m, is: "/"), at(m + 1, is: "/") || at(m + 1, is: "*") { formsComment = true }
        }
        if formsComment { throw .slashFormsComment(position: positions[range.lowerBound]) }
        emit(.operator, range, output: String(flipped))
    }

    // 6.
    private mutating func lexBlockComment() throws(ModeBError) {
        let start = i
        var depth = 1
        var j = i + 2
        while true {
            guard j < s.count else { throw .unterminatedBlockComment(start: positions[start]) }
            if s[j] == "/", at(j + 1, is: "*") {
                depth += 1
                j += 2
            } else if s[j] == "*", at(j + 1, is: "/") {
                depth -= 1
                j += 2
                if depth == 0 { break }
            } else {
                j += 1
            }
        }
        emit(.blockComment, start..<j)
        i = j
    }

    // 8–11: `#`ⁿ `"`, `#`ⁿ `/`, `#` + word, `#`.
    private mutating func lexHash() throws(ModeBError) {
        // The opening as it would read with the markers deleted.
        var k = i
        var n = 0
        var firstMarker: Int?
        while true {
            let m = skipMarkers(k)
            if m > k, firstMarker == nil { firstMarker = k }
            guard m < s.count, s[m] == "#" else {
                k = m
                break
            }
            n += 1
            k = m + 1
        }
        func throwIfMarker(_ core: ModeBLexerCore) throws(ModeBError) {
            if let marker = firstMarker {
                throw .markerInsideToken(marker: core.s[marker], position: core.positions[marker])
            }
        }
        if at(k, is: "\"") {
            try throwIfMarker(self)
            try lexString(hashCount: n)
            return
        }
        if n >= 1, at(k, is: "/") {
            try throwIfMarker(self)
            try lexRegex(hashCount: n)
            return
        }
        if n == 1, let next = at(k), C.isWordStart(next) {
            try throwIfMarker(self)
            let end = try wordEnd(from: k + 1)
            if let table = keywords, let row = table.row(forYiddishScalars: Array(s[i..<end])),
                row.english.unicodeScalars.first == "#"
            {
                emit(.poundKeyword, i..<end, output: row.english, keyword: row.english)
                i = end
            } else {
                emit(.punctuation, i..<(i + 1))
                i += 1
            }
            return
        }
        // 11. A lone `#`.
        emit(.punctuation, i..<(i + 1))
        i += 1
    }

    // 12.
    private mutating func lexBacktick() throws(ModeBError) {
        let start = i
        var j = i + 1
        while true {
            guard j < s.count, !C.isLineEnd(s[j]) else {
                throw .unterminatedBacktick(start: positions[start])
            }
            let c = s[j]
            if c == "`" { break }
            if isLexing {
                if repairingNames, C.isMarker(c) || C.isForbidden(c) {
                    nameRepairs.append(j)
                } else {
                    if C.isMarker(c) { throw .markerInsideToken(marker: c, position: positions[j]) }
                    if C.isForbidden(c) { throw .forbiddenCharacter(scalar: c, position: positions[j]) }
                }
            }
            j += 1
        }
        emitWord(start..<(j + 1), backticked: true)
        i = j + 1
    }

    // 14 (§4.5).
    private mutating func lexNumber() throws(ModeBError) {
        var j = i + 1
        while try follows(j, C.isNumberScalar) { j += 1 }
        let afterDot = tokens.last { $0.kind != .marker }.map { $0.kind == .punctuation && $0.text == "." } ?? false
        if !afterDot, try follows(j, [Self.scalar("."), C.isDigit]) {
            j += 2
            while try follows(j, C.isNumberScalar) { j += 1 }
        }
        let isHex = s[i] == "0" && (at(i + 1, is: "x") || at(i + 1, is: "X"))
        let last = s[j - 1]
        let hasExponent = isHex ? (last == "p" || last == "P") : (last == "e" || last == "E")
        if hasExponent, try follows(j, [{ $0 == "+" || $0 == "-" }, C.isDigit]) {
            j += 2
            while try follows(j, C.isNumberScalar) { j += 1 }
        }
        emit(.number, i..<j)
        i = j
    }

    // 9 (§4.4).
    private mutating func lexRegex(hashCount n: Int) throws(ModeBError) {
        let start = i
        var j = i + n + 1  // after the `/`
        let multiLine = j < s.count && C.isLineEnd(s[j])
        while true {
            guard j < s.count else { throw .unterminatedRegex(start: positions[start]) }
            let c = s[j]
            if c == "\\", let next = at(j + 1), !C.isLineEnd(next) || multiLine {
                j += 2
            } else if c == "/", exactHashes(n, at: j + 1) {
                j += 1 + n
                break
            } else if C.isLineEnd(c), !multiLine {
                throw .unterminatedRegex(start: positions[start])
            } else {
                j += 1
            }
        }
        emit(.regex, start..<j)
        i = j
    }

    // 8 (§4.3).
    private mutating func lexString(hashCount n: Int) throws(ModeBError) {
        let start = i
        let quote = i + n
        let multiLine = at(quote + 1, is: "\"") && at(quote + 2, is: "\"")
        let delimiterLength = multiLine ? 3 : 1
        emit(.stringOpen, start..<(quote + delimiterLength))
        i = quote + delimiterLength

        var textStart: Int?
        // The `\` of each literal `\#ⁿ(` in the text so far: Mode C writes it `/` (D-0144 item 6).
        var mirrored: [Int] = []
        func flush(_ core: inout ModeBLexerCore) {
            if let t = textStart, t < core.i {
                if mirrored.isEmpty {
                    core.emit(.stringText, t..<core.i)
                } else {
                    var out = String.UnicodeScalarView()
                    var next = mirrored.startIndex
                    for k in t..<core.i {
                        if next < mirrored.endIndex, mirrored[next] == k {
                            out.append("/")
                            next += 1
                        } else {
                            out.append(core.s[k])
                        }
                    }
                    core.emit(.stringText, t..<core.i, output: String(out))
                }
            }
            textStart = nil
            mirrored = []
        }
        while true {
            guard i < s.count else { throw .unterminatedString(start: positions[start]) }
            let c = s[i]
            // 1. The closing delimiter.
            if c == "\"", !multiLine || (at(i + 1, is: "\"") && at(i + 2, is: "\"")),
                exactHashes(n, at: i + delimiterLength)
            {
                flush(&self)
                emit(.stringClose, i..<(i + delimiterLength + n))
                i += delimiterLength + n
                return
            }
            // 2. A line end in a single-line string.
            if C.isLineEnd(c), !multiLine { throw .unterminatedString(start: positions[start]) }
            // 3. Interpolation.
            if c == "/", hashes(n, at: i + 1), at(i + 1 + n, is: "(") {
                flush(&self)
                let open = i..<(i + n + 2)
                emit(.interpolationOpen, open, output: "\\" + String(repeating: "#", count: n) + "(")
                i = open.upperBound
                guard try lexCode(inInterpolation: true) else {
                    throw .unterminatedString(start: positions[start])
                }
                emit(.interpolationClose, i..<(i + 1))
                i += 1
                continue
            }
            if c == "\\", hashes(n, at: i + 1) {
                // 4. `\#ⁿ(` is the literal text `/#ⁿ(`, the mirror image of Swift (D-0144 item 6).
                if at(i + 1 + n, is: "(") {
                    if textStart == nil { textStart = i }
                    mirrored.append(i)
                    i += 2 + n
                    continue
                }
                // 5. An escape: the `\`, the `#`s and the next scalar are text.
                if textStart == nil { textStart = i }
                i += 1 + n
                if let next = at(i), !(C.isLineEnd(next) && !multiLine) {
                    i += next == "\r" && at(i + 1, is: "\n") ? 2 : 1
                }
                continue
            }
            // 6. Text.
            if textStart == nil { textStart = i }
            i += 1
        }
    }
}
