// `gikh verify` — fmt form plus a byte-exact B→C→B, per file.
// Specification: docs/fmt-and-verify.md ("gikh verify"). Tests: docs/w05-test-plan.md.

/// One problem `verify` found in a file.
public struct VerifyProblem: Hashable, Sendable {
    public enum Kind: Hashable, Sendable {
        /// The lexer refused the file (any error but a marker inside a token). Nothing else is
        /// checked.
        case unreadable(ModeBError)
        /// A bidi marker inside a token.
        case markerInsideToken(Unicode.Scalar)
        /// A presentation form in a code word.
        case presentationForm(scalar: Unicode.Scalar, storedForm: [Unicode.Scalar])
        /// A letter in a code word whose marks are not in canonical order.
        case markOrder
        /// A recorded variant in a code word.
        case spellingVariant(variant: String, official: String)
        /// The file has no marker in code, and its fmt form has some.
        case noMarkers
        /// The markers between two code tokens are not fmt's (at most one per line).
        case misplacedMarkers(found: [Unicode.Scalar], expected: [Unicode.Scalar])
        /// B→C→B does not give the file back: the first non-marker token that differs.
        case roundTripChanges(from: String, to: String)
        case bToCFailed(BToCError)
        case cToBFailed(CToBError)

        /// The order of the cases above (problems at one position are listed in this order).
        var rank: Int {
            switch self {
            case .unreadable: return 0
            case .markerInsideToken: return 1
            case .presentationForm: return 2
            case .markOrder: return 3
            case .spellingVariant: return 4
            case .noMarkers: return 5
            case .misplacedMarkers: return 6
            case .roundTripChanges: return 7
            case .bToCFailed: return 8
            case .cToBFailed: return 9
            }
        }
    }

    public var kind: Kind
    /// Where in the file (``TextPosition/line`` and ``TextPosition/column`` are printed).
    public var position: TextPosition
    /// The keyword's English word when the problem is a keyword variant (task 0085); `nil`
    /// otherwise.
    public var keyword: String?

    public init(kind: Kind, position: TextPosition, keyword: String? = nil) {
        self.kind = kind
        self.position = position
        self.keyword = keyword
    }

    /// The exact message of docs/fmt-and-verify.md §6.2 (printed after `<file>:<line>:<column>: `).
    public var message: String {
        switch kind {
        case .unreadable(let error):
            return "cannot be read: " + error.message
        case .markerInsideToken(let marker):
            return "bidi marker \(BidiMarker.name(marker)) inside a token"
        case .presentationForm(let scalar, let storedForm):
            return "presentation-form letter \(ScalarName.codePoint(scalar)) in a name; the stored form is "
                + storedForm.map(ScalarName.codePoint).joined(separator: " ")
        case .markOrder:
            return "marks on a letter not in canonical order"
        case .spellingVariant(let variant, let official):
            if let keyword {
                return KeywordVariant.message(variant: variant, official: official, keyword: keyword)
            }
            return "non-official spelling \"\(variant)\"; the official spelling is \"\(official)\""
        case .noMarkers:
            return "not formatted: the file has no bidi markers"
        case .misplacedMarkers(let found, let expected):
            return "bidi markers here are \(Self.names(found)); gikh fmt writes \(Self.names(expected))"
        case .roundTripChanges(let from, let to):
            return "B\u{2192}C\u{2192}B changes \"\(from)\" to \"\(to)\""
        case .bToCFailed(let error):
            let reason: String
            switch error {
            case .modeB(let lexerError): reason = lexerError.message
            case .sourceLocationDirective: reason = "#sourceLocation is not allowed in a .gikh file"
            }
            return "B\u{2192}C fails: " + reason
        case .cToBFailed(let error):
            let reason: String
            switch error {
            case .headerMismatch: reason = "the first line is not the #sourceLocation header"
            case .slashes(let lexerError): reason = lexerError.message
            case .sourceMapMismatch: reason = "the source map does not match the Mode C text"
            }
            return "C\u{2192}B fails: " + reason
        }
    }

    /// `⟨RLM⟩⟨RLI⟩`, or `none`.
    private static func names(_ markers: [Unicode.Scalar]) -> String {
        markers.isEmpty ? "none" : markers.map { "\u{27E8}" + BidiMarker.name($0) + "\u{27E9}" }.joined()
    }
}

/// Checks files against the tables the build would use.
public struct Verifier: Sendable {
    public var keywords: KeywordTable
    public var spellings: SpellingTable
    public var fallbacks: FallbackTable

    public init(keywords: KeywordTable, spellings: SpellingTable, fallbacks: FallbackTable) {
        self.keywords = keywords
        self.spellings = spellings
        self.fallbacks = fallbacks
    }

    /// Every problem of one file, ordered by position and then by the order of
    /// ``VerifyProblem/Kind``'s cases (docs/fmt-and-verify.md §6.1). Empty for fmt output.
    /// `gikhPath` is passed to B→C as is.
    public func verify(_ text: String, gikhPath: String) -> [VerifyProblem] {
        verify(text, gikhPath: gikhPath) { (modeC, keywords) throws(CToBError) -> String in
            try CToB.transpile(modeC.text, sourceMap: modeC.sourceMap, keywords: keywords)
        }
    }

    /// ``verify(_:gikhPath:)`` with the C→B step of the round trip (§6.1 item 5) given by the
    /// caller: `restore` gets B→C's output and the keyword table and returns the Mode B text to
    /// compare byte for byte. A test seam (task 0086); the command line uses
    /// ``verify(_:gikhPath:)``, which passes `CToB.transpile`.
    public func verify(
        _ text: String, gikhPath: String,
        restoring restore: (ModeCFile, KeywordTable) throws(CToBError) -> String
    ) -> [VerifyProblem] {
        // 1. Lex, removing markers inside tokens.
        let repaired: RepairedLexing
        do {
            repaired = try ModeBFormatter.lexer.lexRemovingMarkersInsideTokens(text)
        } catch {
            return [VerifyProblem(kind: .unreadable(error), position: error.position)]
        }

        // 2. Markers inside tokens.
        var problems = repaired.removed.map {
            VerifyProblem(kind: .markerInsideToken($0.marker), position: $0.position)
        }

        // 3. Code words.
        let spelled = ModeBFormatter.spell(repaired.lexed.tokens, spellings: spellings, keywords: keywords)
        for change in spelled.changes {
            let kind: VerifyProblem.Kind
            switch change.kind {
            case .presentationForm(let scalar, let storedForm): kind = .presentationForm(scalar: scalar, storedForm: storedForm)
            case .markOrder: kind = .markOrder
            case .spellingVariant(let variant, let official): kind = .spellingVariant(variant: variant, official: official)
            }
            problems.append(VerifyProblem(kind: kind, position: repaired.inputPosition(of: change.position)))
        }
        // A keyword's variant, left as written by fmt (D-0045).
        for found in spelled.keywordVariants {
            problems.append(
                VerifyProblem(
                    kind: .spellingVariant(variant: found.variant, official: found.official),
                    position: repaired.inputPosition(of: found.position), keyword: found.keyword))
        }

        // 4. Markers between code tokens.
        problems += markerProblems(repaired, formatted: ModeBFormatter.annotate(spelled.bareTokens))

        // 5. B→C→B, only for a file that is otherwise in fmt form.
        if problems.isEmpty, let problem = roundTripProblem(text, gikhPath: gikhPath, restore: restore) {
            problems.append(problem)
        }

        return problems.enumerated().sorted {
            ($0.element.position.offset, $0.element.kind.rank, $0.offset)
                < ($1.element.position.offset, $1.element.kind.rank, $1.offset)
        }.map(\.element)
    }

    // MARK: Marker gaps (§6.1 item 4)

    /// The markers before the first bare token, between two, and after the last; with the offset
    /// (in the lexed text) of the gap's first marker, or of the token after an empty gap.
    private struct Gap {
        var markers: [Unicode.Scalar] = []
        var start: Int?
    }

    private static func gaps(_ tokens: [ModeBToken]) -> [Gap] {
        var result = [Gap()]
        for token in tokens {
            if token.kind == .marker {
                if result[result.count - 1].start == nil { result[result.count - 1].start = token.range.start.offset }
                result[result.count - 1].markers.append(contentsOf: token.text.unicodeScalars)
            } else {
                result.append(Gap())
            }
        }
        return result
    }

    private func markerProblems(_ repaired: RepairedLexing, formatted: String) -> [VerifyProblem] {
        let given = repaired.lexed.tokens
        let start = TextPosition(offset: 0, utf8Offset: 0, line: 1, column: 1)
        guard given.contains(where: { $0.kind == .marker }) else {
            return formatted.unicodeScalars.contains(where: BidiMarker.isMarker)
                ? [VerifyProblem(kind: .noMarkers, position: start)] : []
        }
        // fmt's output lexes to the same bare tokens plus its markers (§3.7), so the gaps of the
        // two texts correspond one to one.
        guard let wanted = try? ModeBFormatter.lexer.lex(formatted).tokens else { return [] }
        let givenGaps = Self.gaps(given)
        let wantedGaps = Self.gaps(wanted)
        let bare = given.filter { $0.kind != .marker }
        let sourceEnd = repaired.lexed.source.unicodeScalars.count
        var reportedLines = Set<Int>()
        var problems: [VerifyProblem] = []
        for (index, (found, expected)) in zip(givenGaps, wantedGaps).enumerated() where found.markers != expected.markers {
            let offset = found.start ?? (index < bare.count ? bare[index].range.start.offset : sourceEnd)
            let position = repaired.inputPosition(of: TextPosition(offset: offset, utf8Offset: 0, line: 0, column: 0))
            guard reportedLines.insert(position.line).inserted else { continue }
            problems.append(
                VerifyProblem(kind: .misplacedMarkers(found: found.markers, expected: expected.markers), position: position))
        }
        return problems
    }

    // MARK: B→C→B (§6.1 item 5)

    private func roundTripProblem(
        _ text: String, gikhPath: String,
        restore: (ModeCFile, KeywordTable) throws(CToBError) -> String
    ) -> VerifyProblem? {
        let start = TextPosition(offset: 0, utf8Offset: 0, line: 1, column: 1)
        let modeC: ModeCFile
        do {
            modeC = try BToC.transpile(
                text, gikhPath: gikhPath, dictionaries: ModeCDictionaries(keywords: keywords, fallbacks: fallbacks))
        } catch {
            let position: TextPosition
            switch error {
            case .modeB(let lexerError): position = lexerError.position
            case .sourceLocationDirective(let directive): position = directive
            }
            return VerifyProblem(kind: .bToCFailed(error), position: position)
        }
        let back: String
        do {
            back = try restore(modeC, keywords)
        } catch {
            var position = start
            if case .sourceMapMismatch(let entry) = error {
                position = Self.position(line: entry.gikhLine, column: entry.gikhColumn, in: text) ?? start
            }
            return VerifyProblem(kind: .cToBFailed(error), position: position)
        }
        // The decision is the byte comparison; the token walk only names the difference.
        if Array(back.utf8) == Array(text.utf8) { return nil }
        return Self.firstChange(from: text, to: back)
    }

    /// The first non-marker token of `text` whose scalars differ from the corresponding token of
    /// `back`. When the tokens agree and only markers differ (B→C→B gives fmt's placement), the
    /// first scalar that differs, with both sides empty.
    private static func firstChange(from text: String, to back: String) -> VerifyProblem {
        let given = (try? ModeBFormatter.lexer.lex(text).tokens.filter { $0.kind != .marker }) ?? []
        let returned = (try? ModeBFormatter.lexer.lex(back).tokens.filter { $0.kind != .marker }) ?? []
        for index in 0..<max(given.count, returned.count) {
            let from = index < given.count ? given[index].text : ""
            let to = index < returned.count ? returned[index].text : ""
            if !HebrewText.sameScalars(from, to) {
                let positions = ModeBCharacters.positions(Array(text.unicodeScalars))
                let position = index < given.count ? given[index].range.start : positions[positions.count - 1]
                return VerifyProblem(kind: .roundTripChanges(from: from, to: to), position: position)
            }
        }
        let a = Array(text.unicodeScalars)
        let b = Array(back.unicodeScalars)
        var index = 0
        while index < a.count, index < b.count, a[index] == b[index] { index += 1 }
        return VerifyProblem(kind: .roundTripChanges(from: "", to: ""), position: ModeBCharacters.positions(a)[index])
    }

    /// The position of `line`:`column` (scalars) in `text`.
    private static func position(line: Int, column: Int, in text: String) -> TextPosition? {
        ModeBCharacters.positions(Array(text.unicodeScalars)).first { $0.line == line && $0.column == column }
    }
}
