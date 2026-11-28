// Internal: the character classes of docs/mode-b-lexer.md §3.2, and positions (§2).

enum ModeBCharacters {

    static func isMarker(_ s: Unicode.Scalar) -> Bool { BidiMarker.isMarker(s) }

    /// Default_Ignorable_Code_Point or Bidi_Control, other than the five markers (§4.1).
    static func isForbidden(_ s: Unicode.Scalar) -> Bool {
        if s.value < 0x80 { return false }
        if isMarker(s) { return false }
        return s.properties.isDefaultIgnorableCodePoint || s.properties.isBidiControl
    }

    /// Default-ignorable or bidi-control, markers included: never part of a word or operator.
    private static func isIgnorable(_ s: Unicode.Scalar) -> Bool {
        s.value >= 0x80 && (s.properties.isDefaultIgnorableCodePoint || s.properties.isBidiControl)
    }

    private static let identifierHead: [ClosedRange<UInt32>] = [
        0x00A8...0x00A8, 0x00AA...0x00AA, 0x00AD...0x00AD, 0x00AF...0x00AF, 0x00B2...0x00B5,
        0x00B7...0x00BA, 0x00BC...0x00BE, 0x00C0...0x00D6, 0x00D8...0x00F6, 0x00F8...0x00FF,
        0x0100...0x02FF, 0x0370...0x167F, 0x1681...0x180D, 0x180F...0x1DBF, 0x1E00...0x1FFF,
        0x200B...0x200D, 0x202A...0x202E, 0x203F...0x2040, 0x2054...0x2054, 0x2060...0x206F,
        0x2070...0x20CF, 0x2100...0x218F, 0x2460...0x24FF, 0x2776...0x2793, 0x2C00...0x2DFF,
        0x2E80...0x2FFF, 0x3004...0x3007, 0x3021...0x302F, 0x3031...0x303F, 0x3040...0xD7FF,
        0xF900...0xFD3D, 0xFD40...0xFDCF, 0xFDF0...0xFE1F, 0xFE30...0xFE44, 0xFE47...0xFFFD,
    ]

    private static let identifierCombining: [ClosedRange<UInt32>] = [
        0x0300...0x036F, 0x1DC0...0x1DFF, 0x20D0...0x20FF, 0xFE20...0xFE2F,
    ]

    private static let operatorHead: [ClosedRange<UInt32>] = [
        0x00A1...0x00A7, 0x00A9...0x00A9, 0x00AB...0x00AC, 0x00AE...0x00AE, 0x00B0...0x00B1,
        0x00B6...0x00B6, 0x00BB...0x00BB, 0x00BF...0x00BF, 0x00D7...0x00D7, 0x00F7...0x00F7,
        0x2016...0x2017, 0x2020...0x2027, 0x2030...0x203E, 0x2041...0x2053, 0x2055...0x205E,
        0x2190...0x23FF, 0x2500...0x2775, 0x2794...0x2BFF, 0x2E00...0x2E7F, 0x3001...0x3003,
        0x3008...0x3020, 0x3030...0x3030,
    ]

    private static let operatorCombining: [ClosedRange<UInt32>] = [
        0x0300...0x036F, 0x1DC0...0x1DFF, 0x20D0...0x20FF, 0xFE00...0xFE0F, 0xFE20...0xFE2F,
        0xE0100...0xE01EF,
    ]

    private static func contains(_ ranges: [ClosedRange<UInt32>], _ value: UInt32) -> Bool {
        ranges.contains { $0.contains(value) }
    }

    static func isASCIILetter(_ s: Unicode.Scalar) -> Bool {
        (0x41...0x5A).contains(s.value) || (0x61...0x7A).contains(s.value)
    }

    static func isDigit(_ s: Unicode.Scalar) -> Bool { (0x30...0x39).contains(s.value) }

    static func isWordStart(_ s: Unicode.Scalar) -> Bool {
        if s.value < 0x80 { return s == "_" || isASCIILetter(s) }
        if isIgnorable(s) { return false }
        if s.value >= 0x10000 {
            return s.value <= 0xEFFFD && (s.value & 0xFFFF) < 0xFFFE
        }
        return contains(identifierHead, s.value)
    }

    static func isWordScalar(_ s: Unicode.Scalar) -> Bool {
        if isWordStart(s) || isDigit(s) { return true }
        return !isIgnorable(s) && contains(identifierCombining, s.value)
    }

    static func isOperatorHead(_ s: Unicode.Scalar) -> Bool {
        switch s {
        case "=", "-", "+", "!", "*", "%", "<", ">", "&", "|", "^", "~", "?", "\\": return true
        default: break
        }
        if s.value < 0x80 { return false }
        return !isIgnorable(s) && contains(operatorHead, s.value)
    }

    static func isOperatorScalar(_ s: Unicode.Scalar) -> Bool {
        isOperatorHead(s) || (!isIgnorable(s) && contains(operatorCombining, s.value))
    }

    static func isWhitespace(_ s: Unicode.Scalar) -> Bool {
        s == " " || s == "\t" || s.value == 0x0B || s.value == 0x0C
    }

    static func isLineEnd(_ s: Unicode.Scalar) -> Bool { s == "\n" || s == "\r" }

    static func isNumberScalar(_ s: Unicode.Scalar) -> Bool {
        isDigit(s) || isASCIILetter(s) || s == "_"
    }

    static func isPunctuation(_ s: Unicode.Scalar) -> Bool {
        switch s {
        case "(", ")", "[", "]", "{", "}", ",", ":", ";", "@", ".", "$": return true
        default: return false
        }
    }

    /// The position of every scalar boundary of `scalars` (count + 1 positions), §2.
    static func positions(_ scalars: [Unicode.Scalar]) -> [TextPosition] {
        var result: [TextPosition] = []
        result.reserveCapacity(scalars.count + 1)
        var utf8 = 0
        var line = 1
        var column = 1
        for index in 0...scalars.count {
            result.append(TextPosition(offset: index, utf8Offset: utf8, line: line, column: column))
            if index == scalars.count { break }
            let s = scalars[index]
            if s == "\n" {
                if index > 0, scalars[index - 1] == "\r" {
                    // The second half of `\r\n`: the line end was counted at the `\r`.
                } else {
                    line += 1
                    column = 1
                }
            } else if s == "\r" {
                line += 1
                column = 1
            } else {
                column += 1
            }
            utf8 += UTF8.width(s)
        }
        return result
    }
}
