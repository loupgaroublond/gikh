// Internal helpers shared by the W02 code: scalar classes and the word splitter of
// docs/lexicon-format.md section 2.4.

enum HebrewText {
    /// A Hebrew letter: U+05D0–U+05EA (finals included) or the ligatures U+05F0–U+05F2.
    static func isLetter(_ s: Unicode.Scalar) -> Bool {
        (0x05D0...0x05EA).contains(s.value) || (0x05F0...0x05F2).contains(s.value)
    }

    /// A Hebrew mark: a scalar in U+0591–U+05C7 whose canonical combining class is not 0.
    static func isMark(_ s: Unicode.Scalar) -> Bool {
        (0x0591...0x05C7).contains(s.value) && s.properties.canonicalCombiningClass.rawValue != 0
    }

    static func isGershayim(_ s: Unicode.Scalar) -> Bool { s == Orthography.gershayim }

    static func isMaqaf(_ s: Unicode.Scalar) -> Bool { s == Orthography.maqaf }

    /// True if the scalar at `i` belongs to a Yiddish word: a letter, a mark, or a ״ with a
    /// letter or mark right before it and a letter right after it.
    static func isWordScalar(_ scalars: [Unicode.Scalar], at i: Int) -> Bool {
        let s = scalars[i]
        if isLetter(s) || isMark(s) { return true }
        guard isGershayim(s), i > 0, i + 1 < scalars.count else { return false }
        return (isLetter(scalars[i - 1]) || isMark(scalars[i - 1])) && isLetter(scalars[i + 1])
    }

    /// The Yiddish words of `scalars` as half-open index ranges, in order.
    static func wordRanges(_ scalars: [Unicode.Scalar]) -> [Range<Int>] {
        var ranges: [Range<Int>] = []
        var start: Int?
        for i in scalars.indices {
            if isWordScalar(scalars, at: i) {
                if start == nil { start = i }
            } else if let s = start {
                ranges.append(s..<i)
                start = nil
            }
        }
        if let s = start { ranges.append(s..<scalars.count) }
        return ranges
    }

    static func string<S: Sequence>(_ scalars: S) -> String where S.Element == Unicode.Scalar {
        var view = String.UnicodeScalarView()
        view.append(contentsOf: scalars)
        return String(view)
    }

    /// Exact scalar equality (never canonical equivalence).
    static func sameScalars(_ a: String, _ b: String) -> Bool {
        a.unicodeScalars.elementsEqual(b.unicodeScalars)
    }

    /// Empty or only whitespace.
    static func isBlank(_ s: String) -> Bool {
        s.unicodeScalars.allSatisfy { $0.properties.isWhitespace }
    }

    static func isASCIILower(_ s: Unicode.Scalar) -> Bool { (0x61...0x7A).contains(s.value) }
    static func isASCIIUpper(_ s: Unicode.Scalar) -> Bool { (0x41...0x5A).contains(s.value) }
    static func isASCIIDigit(_ s: Unicode.Scalar) -> Bool { (0x30...0x39).contains(s.value) }
    static func isASCIILetter(_ s: Unicode.Scalar) -> Bool { isASCIILower(s) || isASCIIUpper(s) }
}
