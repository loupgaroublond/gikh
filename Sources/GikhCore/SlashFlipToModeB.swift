// Internal: SlashFlip.toModeB, the inverse of the Mode B slash mapping (docs/mode-b-lexer.md §5.4).
// Reads Mode C with the same states as the lexer: code, string body, comment, regex literal.

private typealias C = ModeBCharacters

struct ModeCSlashFlip {
    let s: [Unicode.Scalar]
    let positions: [TextPosition]
    private(set) var output = String.UnicodeScalarView()
    private var i = 0

    init(text: String) {
        s = Array(text.unicodeScalars)
        positions = C.positions(s)
    }

    private func at(_ k: Int) -> Unicode.Scalar? { k < s.count ? s[k] : nil }

    private func at(_ k: Int, is scalar: Unicode.Scalar) -> Bool { k < s.count && s[k] == scalar }

    private func hashes(_ n: Int, at k: Int) -> Bool {
        guard k + n <= s.count else { return false }
        for j in k..<(k + n) where s[j] != "#" { return false }
        return true
    }

    private mutating func copy(_ range: Range<Int>) {
        output.append(contentsOf: s[range])
        i = range.upperBound
    }

    mutating func run() throws(ModeBError) {
        let stoppedAtClose = try code(inInterpolation: false)
        assert(!stoppedAtClose)
    }

    /// Code until the end of the text or, inside an interpolation, the `)` at depth 0 (not
    /// consumed; returns true).
    private mutating func code(inInterpolation: Bool) throws(ModeBError) -> Bool {
        var depth = 0
        while i < s.count {
            let c = s[i]
            switch c {
            case "/":
                if at(i + 1, is: "/") {
                    var j = i + 2
                    while j < s.count, !C.isLineEnd(s[j]) { j += 1 }
                    copy(i..<j)
                } else if at(i + 1, is: "*") {
                    try blockComment()
                } else {
                    output.append("\\")
                    i += 1
                }
            case "\\":
                if at(i + 1, is: "/") || at(i + 1, is: "*") {
                    throw .slashFormsComment(position: positions[i])
                }
                output.append("/")
                i += 1
            case "#", "\"":
                let n = countHashes(from: i)
                if at(i + n, is: "\"") {
                    try string(hashCount: n)
                } else if n >= 1, at(i + n, is: "/") {
                    try regex(hashCount: n)
                } else {
                    copy(i..<(i + max(n, 1)))
                }
            case "`":
                var j = i + 1
                while true {
                    guard j < s.count, !C.isLineEnd(s[j]) else { throw .unterminatedBacktick(start: positions[i]) }
                    if s[j] == "`" { break }
                    j += 1
                }
                copy(i..<(j + 1))
            case "(":
                if inInterpolation { depth += 1 }
                copy(i..<(i + 1))
            case ")":
                if inInterpolation {
                    if depth == 0 { return true }
                    depth -= 1
                }
                copy(i..<(i + 1))
            default:
                copy(i..<(i + 1))
            }
        }
        return false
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

    private mutating func blockComment() throws(ModeBError) {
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
        copy(start..<j)
    }

    private mutating func regex(hashCount n: Int) throws(ModeBError) {
        let start = i
        var j = i + n + 1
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
        copy(start..<j)
    }

    private mutating func string(hashCount n: Int) throws(ModeBError) {
        let start = i
        let quote = i + n
        let multiLine = at(quote + 1, is: "\"") && at(quote + 2, is: "\"")
        let delimiterLength = multiLine ? 3 : 1
        copy(start..<(quote + delimiterLength))
        while true {
            guard i < s.count else { throw .unterminatedString(start: positions[start]) }
            let c = s[i]
            if c == "\"", !multiLine || (at(i + 1, is: "\"") && at(i + 2, is: "\"")),
                exactHashes(n, at: i + delimiterLength)
            {
                copy(i..<(i + delimiterLength + n))
                return
            }
            if C.isLineEnd(c), !multiLine { throw .unterminatedString(start: positions[start]) }
            if c == "/", hashes(n, at: i + 1), at(i + 1 + n, is: "(") {
                // The literal text `/#ⁿ(` is Mode B `\#ⁿ(` (D-0144 item 6).
                output.append("\\")
                i += 1
                copy(i..<(i + n + 1))
                continue
            }
            if c == "\\", hashes(n, at: i + 1) {
                if at(i + 1 + n, is: "(") {
                    // Mode C interpolation `\#ⁿ(` is Mode B `/#ⁿ(`.
                    output.append("/")
                    i += 1
                    copy(i..<(i + n + 1))
                    guard try code(inInterpolation: true) else {
                        throw .unterminatedString(start: positions[start])
                    }
                    copy(i..<(i + 1))
                    continue
                }
                var j = i + 1 + n
                if let next = at(j), !(C.isLineEnd(next) && !multiLine) {
                    j += next == "\r" && at(j + 1, is: "\n") ? 2 : 1
                }
                copy(i..<j)
                continue
            }
            copy(i..<(i + 1))
        }
    }
}
