// Internal: the casing round trip of docs/lexicon-format.md section 5.

enum NameConversionAlgorithm {

    // MARK: English → Yiddish (5.1)

    private enum SegmentKind {
        case lowerWord, capitalizedWord, acronym, digits
    }

    private struct Segment {
        var kind: SegmentKind
        var text: [Unicode.Scalar]
        var startsUpper: Bool { text.first.map(HebrewText.isASCIIUpper) ?? false }
    }

    private enum RunKind { case lower, upper, digit }

    /// Step 2: the segments of one `_`-free part.
    private static func segments(_ part: ArraySlice<Unicode.Scalar>) -> [Segment] {
        // Maximal runs of one class.
        var runs: [(kind: RunKind, text: [Unicode.Scalar])] = []
        for s in part {
            let kind: RunKind =
                HebrewText.isASCIILower(s) ? .lower : HebrewText.isASCIIUpper(s) ? .upper : .digit
            if let last = runs.last, last.kind == kind {
                runs[runs.count - 1].text.append(s)
            } else {
                runs.append((kind, [s]))
            }
        }
        func upperSegment(_ text: [Unicode.Scalar]) -> Segment {
            Segment(kind: text.count >= 2 ? .acronym : .capitalizedWord, text: text)
        }
        var result: [Segment] = []
        var i = 0
        while i < runs.count {
            let run = runs[i]
            switch run.kind {
            case .digit:
                result.append(Segment(kind: .digits, text: run.text))
            case .lower:
                result.append(Segment(kind: .lowerWord, text: run.text))
            case .upper:
                if i + 1 < runs.count, runs[i + 1].kind == .lower {
                    let lower = runs[i + 1].text
                    if run.text.count >= 2 {
                        result.append(upperSegment(Array(run.text.dropLast())))
                    }
                    result.append(Segment(kind: .capitalizedWord, text: [run.text.last!] + lower))
                    i += 1
                } else {
                    result.append(upperSegment(run.text))
                }
            }
            i += 1
        }
        return result
    }

    static func toYiddish(_ english: String, lookup: (String) -> [LexiconEntry]) -> NameConversion {
        let scalars = Array(english.unicodeScalars)
        let supported = !scalars.isEmpty && scalars.allSatisfy {
            HebrewText.isASCIILetter($0) || HebrewText.isASCIIDigit($0) || $0 == "_"
        }
        guard supported else { return NameConversion(text: english, issues: [.unsupportedName]) }

        var output = String.UnicodeScalarView()
        var issues: [ConversionIssue] = []
        for (partIndex, part) in scalars.split(separator: "_", omittingEmptySubsequences: false).enumerated() {
            if partIndex > 0 { output.append("_") }
            let segments = segments(part)
            // Step 3: look up; nil means the segment stays as written.
            let written: [String?] = segments.map { segment in
                let text = HebrewText.string(segment.text)
                let key: String
                switch segment.kind {
                case .digits: return nil
                case .lowerWord, .acronym: key = text
                case .capitalizedWord: key = text.lowercased()
                }
                let matches = lookup(key)
                switch matches.count {
                case 1:
                    // An entry marked non-final is written as it is spelled (D-0144 item 1).
                    return matches[0].nonFinal ? matches[0].yiddish : Orthography.applyingFinalForms(matches[0].yiddish)
                case 0:
                    issues.append(.untranslated(word: text))
                    return nil
                default:
                    issues.append(.ambiguous(word: text, candidates: matches.map(\.reference)))
                    return nil
                }
            }
            // Step 4: assemble.
            if let first = segments.first, first.kind == .capitalizedWord, written[0] != nil {
                output.append(Orthography.gershayim)
            }
            for (index, segment) in segments.enumerated() {
                if index > 0, segment.startsUpper, written[index - 1] != nil || written[index] != nil {
                    output.append(Orthography.maqaf)
                }
                if let yiddish = written[index] {
                    output.append(contentsOf: yiddish.unicodeScalars)
                } else {
                    output.append(contentsOf: segment.text)
                }
            }
        }
        return NameConversion(text: String(output), issues: issues)
    }

    // MARK: Yiddish → English (5.2)

    private enum Token {
        case word(String)
        case latin([Unicode.Scalar])
        case digits([Unicode.Scalar])
        case maqaf
    }

    /// The tokens of one part and whether it has a leading ״, or nil if the part is outside
    /// the grammar.
    private static func tokenize(_ part: [Unicode.Scalar]) -> (leadingGershayim: Bool, tokens: [Token])? {
        var i = 0
        var leading = false
        if let first = part.first, HebrewText.isGershayim(first) {
            guard part.count > 1, HebrewText.isLetter(part[1]) else { return nil }
            leading = true
            i = 1
        }
        var tokens: [Token] = []
        while i < part.count {
            let s = part[i]
            if HebrewText.isWordScalar(part, at: i) {
                let start = i
                while i < part.count, HebrewText.isWordScalar(part, at: i) { i += 1 }
                tokens.append(.word(HebrewText.string(part[start..<i])))
            } else if HebrewText.isASCIILetter(s) {
                let start = i
                while i < part.count, HebrewText.isASCIILetter(part[i]) { i += 1 }
                tokens.append(.latin(Array(part[start..<i])))
            } else if HebrewText.isASCIIDigit(s) {
                let start = i
                while i < part.count, HebrewText.isASCIIDigit(part[i]) { i += 1 }
                tokens.append(.digits(Array(part[start..<i])))
            } else if HebrewText.isMaqaf(s) {
                // Only between two tokens.
                guard let previous = tokens.last else { return nil }
                if case .maqaf = previous { return nil }
                guard i + 1 < part.count, !HebrewText.isMaqaf(part[i + 1]) else { return nil }
                tokens.append(.maqaf)
                i += 1
            } else {
                // A disallowed scalar, or a ״ that is neither leading nor internal.
                return nil
            }
        }
        return (leading, tokens)
    }

    /// `tokens` with every run `word ־ word (־ word)…` that is the `yiddish` of a lexicon entry
    /// replaced by one word token (its text keeps the maqafs). The longest run anywhere in the
    /// name is taken first, the leftmost of equally long ones; then the same on each side of it.
    /// So with `takeover` איבער־נעמען in the lexicon, איבער־איבער־נעמען is `over`, `takeover`.
    private static func joiningCompounds(_ tokens: [Token], lookup: (String) -> [LexiconEntry]) -> [Token] {
        func text(_ token: Token) -> String? {
            switch token {
            case .word(let word): return word
            case .maqaf: return String(Orthography.maqaf)
            case .latin, .digits: return nil
            }
        }
        func isWord(_ token: Token) -> Bool { if case .word = token { return true } else { return false } }
        func join(_ range: Range<Int>) -> [Token] {
            guard range.count >= 3 else { return Array(tokens[range]) }
            // A run of n words covers 2n − 1 tokens.
            var length = range.count % 2 == 1 ? range.count : range.count - 1
            while length >= 3 {
                var start = range.lowerBound
                while start + length <= range.upperBound {
                    let span = start..<(start + length)
                    if isWord(tokens[start]), isWord(tokens[span.upperBound - 1]),
                        let parts = Optional(tokens[span].map(text)), !parts.contains(where: { $0 == nil })
                    {
                        let joined = parts.compactMap { $0 }.joined()
                        if !lookup(joined).isEmpty {
                            return join(range.lowerBound..<start) + [.word(joined)] + join(span.upperBound..<range.upperBound)
                        }
                    }
                    start += 1
                }
                length -= 2
            }
            return Array(tokens[range])
        }
        return join(0..<tokens.count)
    }

    private static func capitalized(_ word: String) -> String {
        guard let first = word.unicodeScalars.first else { return word }
        return String(first).uppercased() + String(word.unicodeScalars.dropFirst())
    }

    static func toEnglish(_ yiddish: String, lookup: (String) -> [LexiconEntry]) -> NameConversion {
        let scalars = Array(yiddish.unicodeScalars)
        let unsupported = NameConversion(text: yiddish, issues: [.unsupportedName])
        guard !scalars.isEmpty else { return unsupported }
        var parts: [(leadingGershayim: Bool, tokens: [Token])] = []
        for part in scalars.split(separator: "_", omittingEmptySubsequences: false) {
            guard let tokenized = tokenize(Array(part)) else { return unsupported }
            parts.append(tokenized)
        }

        var output = ""
        var issues: [ConversionIssue] = []
        for (partIndex, part) in parts.enumerated() {
            if partIndex > 0 { output += "_" }
            // Compound entries first, the longest first (D-0144 item 2): a run of words joined by
            // maqaf that is one lexicon entry is one word of the name.
            let tokens = joiningCompounds(part.tokens, lookup: lookup)
            // Render every token; `inHebrew` records which ones stay in Hebrew letters.
            var rendered: [String] = []
            var inHebrew: [Bool] = []
            for (index, token) in tokens.enumerated() {
                switch token {
                case .latin(let text), .digits(let text):
                    rendered.append(HebrewText.string(text))
                    inHebrew.append(false)
                case .maqaf:
                    rendered.append(String(Orthography.maqaf))
                    inHebrew.append(false)
                case .word(let word):
                    let isFirstWithGershayim = index == 0 && part.leadingGershayim
                    let afterMaqaf: Bool
                    if index > 0, case .maqaf = tokens[index - 1] { afterMaqaf = true } else { afterMaqaf = false }
                    let matches = lookup(word)
                    if matches.count == 1, let english = matches[0].english,
                        let casing = matches[0].casing, !(casing == .acronym && isFirstWithGershayim)
                    {
                        if casing == .word && (isFirstWithGershayim || afterMaqaf) {
                            rendered.append(capitalized(english))
                        } else {
                            rendered.append(english)
                        }
                        inHebrew.append(false)
                    } else {
                        if matches.count > 1 {
                            issues.append(.ambiguous(word: word, candidates: matches.map(\.reference)))
                        } else {
                            issues.append(.untranslated(word: word))
                        }
                        rendered.append(word)
                        inHebrew.append(true)
                    }
                }
            }
            if part.leadingGershayim, inHebrew.first == true {
                output.unicodeScalars.append(Orthography.gershayim)
            }
            for (index, token) in tokens.enumerated() {
                if case .maqaf = token {
                    // A maqaf always sits between two tokens.
                    if inHebrew[index - 1] || inHebrew[index + 1] { output += rendered[index] }
                } else {
                    output += rendered[index]
                }
            }
        }
        return NameConversion(text: output, issues: issues)
    }
}
