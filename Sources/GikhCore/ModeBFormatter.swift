// `gikh fmt` — the one official form of a `.gikh` file (design doc, "gikh fmt"): normalized code
// words, official spellings, and the bidi markers of strategy 5, placed by the annotator.
// Specification: docs/fmt-and-verify.md. Tests: docs/w05-test-plan.md.

/// A change `fmt` made to a code word (markers are not listed: they are always re-placed).
public struct FormatChange: Hashable, Sendable {
    public enum Kind: Hashable, Sendable {
        /// A Hebrew presentation form (U+FB1D–U+FB4E) decomposed to its stored form.
        case presentationForm(scalar: Unicode.Scalar, storedForm: [Unicode.Scalar])
        /// The marks after a letter were put in canonical order. Position: the letter.
        case markOrder
        /// A recorded variant rewritten to the official spelling. Position: the variant's first
        /// scalar.
        case spellingVariant(variant: String, official: String)
    }

    public var kind: Kind
    /// Where in the input text.
    public var position: TextPosition

    public init(kind: Kind, position: TextPosition) {
        self.kind = kind
        self.position = position
    }
}

/// A recorded variant of a keyword's Yiddish word, found in a code word outside backticks
/// (task 0085, D-0045): fmt does not rewrite it, it warns. The two-letter spelling of the word's
/// ligatures is not one: fmt rewrites it (D-0152 item 3).
public struct KeywordVariant: Hashable, Sendable {
    /// The variant as written (stored form).
    public var variant: String
    /// The keyword's Yiddish word (``KeywordRow/yiddish``).
    public var official: String
    /// The keyword's English word, e.g. `init`.
    public var keyword: String
    /// The position of the variant's first scalar, in the input text.
    public var position: TextPosition
    /// The warning text.
    public var message: String

    public init(variant: String, official: String, keyword: String, position: TextPosition, message: String) {
        self.variant = variant
        self.official = official
        self.keyword = keyword
        self.position = position
        self.message = message
    }

    /// The text of docs/fmt-and-verify.md §6.2 for a keyword variant (`verify`'s line after
    /// `<file>:<line>:<column>: `, `gikh fmt`'s after `warning: `).
    static func message(variant: String, official: String, keyword: String) -> String {
        "\"\(variant)\" is a spelling variant of the keyword \"\(official)\" (\(keyword)); write it as \"\(official)\" if the keyword is meant, or in backticks if it is a name"
    }
}

/// The result of ``ModeBFormatter/format(_:spellings:)``.
public struct FormattedModeB: Sendable {
    /// The text in fmt form (or build form, with ``SpellingTable/none``).
    public let text: String
    /// Every spelling change, in input order.
    public let changes: [FormatChange]
    /// Every keyword variant left as written, in input order (only from
    /// ``ModeBFormatter/format(_:spellings:keywords:)``).
    public let keywordVariants: [KeywordVariant]
    /// Every invisible format character that stood inside a name and was deleted (D-0146 item 1),
    /// in input order, each with its position in the input.
    public let removed: [RemovedMarker]

    /// Every group of names that differ in the input and that `text` writes alike (D-0158 item 2),
    /// in input order of each group's first place (only from
    /// ``ModeBFormatter/format(_:spellings:keywords:)``, which can tell a declaration and a
    /// keyword). `gikh fmt` writes no file of a call that has one; over several files:
    /// ``ModeBFormatter/joinedNames(in:)``.
    public var joinedNames: [JoinedNames] { ModeBFormatter.joinedNames(in: [(file: nil, result: self)]) }

    /// The names of the file by spelling, for ``ModeBFormatter/joinedNames(in:)``; nil without a
    /// keyword table.
    let names: ModeBFormatter.FileNames?

    public init(
        text: String, changes: [FormatChange], keywordVariants: [KeywordVariant] = [], removed: [RemovedMarker] = []
    ) {
        self.init(text: text, changes: changes, keywordVariants: keywordVariants, removed: removed, names: nil)
    }

    init(
        text: String, changes: [FormatChange], keywordVariants: [KeywordVariant], removed: [RemovedMarker],
        names: ModeBFormatter.FileNames?
    ) {
        self.text = text
        self.changes = changes
        self.keywordVariants = keywordVariants
        self.removed = removed
        self.names = names
    }
}

/// Two or more names that are different in the input (exact scalars, the backticks around a name
/// not counted) and that the official form writes as one (D-0158 item 2): by a final form, a
/// removed invisible character, a presentation form, mark order or a recorded variant. Which
/// spellings are names of their own: ``ModeBFormatter/joinedNames(in:)``. Formatting
/// such a file could change what the program means, so `gikh fmt` reports it and leaves the file.
public struct JoinedNames: Hashable, Sendable {
    public struct Place: Hashable, Sendable {
        /// The name as written in the input (invisible characters included, no backticks).
        public var written: String
        /// The position of the name's first scalar where it is declared so, or else at the first
        /// place it is written so.
        public var position: TextPosition
        /// The file the place is in, as given to ``ModeBFormatter/joinedNames(in:)``; nil for the
        /// one file of ``FormattedModeB/joinedNames``.
        public var file: String? = nil
    }
    /// What all of them would be written as.
    public var official: String
    /// One place per different spelling, in input order; two or more.
    public var places: [Place]

    /// What `gikh fmt` says after `<file>:<line>:<column>: error: ` at `place`.
    public func message(at place: Place) -> String {
        let others = places.filter { $0 != place }.map { other in
            let file = other.file != place.file ? (other.file.map { $0 + ":" } ?? "") : ""
            return "\"\(Self.visible(other.written))\" (\(file)\(other.position.line):\(other.position.column))"
        }
        return "formatting would join two names: \"\(Self.visible(place.written))\" and \(others.joined(separator: ", ")) "
            + "would both be written \"\(official)\"; the file is left as it is"
    }

    /// `name` with every invisible format character written as `<U+XXXX>`.
    static func visible(_ name: String) -> String {
        name.unicodeScalars.map {
            $0.properties.generalCategory == .format ? "<\(ScalarName.codePoint($0))>" : String($0)
        }.joined()
    }
}

extension RemovedMarker {
    /// What `gikh fmt` says after `<file>:<line>:<column>: warning: ` when it deletes the character
    /// (D-0156 item 5): the code point, and the name of one of the five bidi markers.
    public var removalMessage: String {
        let name = BidiMarker.isMarker(marker) ? " (\(BidiMarker.name(marker)))" : ""
        return "removed the invisible character \(ScalarName.codePoint(marker))\(name) from inside a name"
    }
}

public enum ModeBFormatter {

    /// `gikh fmt` (docs/fmt-and-verify.md §2, §3):
    ///
    /// 1. Lex with an empty keyword table. An invisible format character inside a name is deleted
    ///    and listed in ``FormattedModeB/removed`` (D-0146 item 1); every other ``ModeBError`` is
    ///    thrown. With ``SpellingTable/none`` (the build form) nothing is deleted: the error is
    ///    thrown, `markerInsideToken` included.
    /// 2. Each `word` token (names, keyword words, backticked words, the word after `#`, in any
    ///    code, interpolations included): `Orthography.normalize`, then each Yiddish word of the
    ///    result that is a variant in `spellings` (exact scalars) is replaced by its official
    ///    spelling, and any other word of two letters or more that ends in a bare כ מ נ פ צ gets
    ///    the final form (D-0144 item 1; not with ``SpellingTable/none``). String text, comments
    ///    and regex literals are never changed.
    /// 3. Every marker in code is dropped and the annotator places the markers of the rule.
    ///
    /// Whitespace, line ends, string text, comments, regex literals and every other token are
    /// copied exactly. Idempotent.
    public static func format(_ text: String, spellings: SpellingTable) throws(ModeBError) -> FormattedModeB {
        let repaired = try lexForFormatting(text, strict: !spellings.isSpelling)
        let spelled = spell(repaired.lexed.tokens, spellings: spellings)
        return FormattedModeB(
            text: annotate(spelled.bareTokens),
            changes: spelled.changes.map { FormatChange(kind: $0.kind, position: repaired.inputPosition(of: $0.position)) },
            removed: repaired.removed)
    }

    /// `gikh fmt` as the command line runs it (docs/fmt-and-verify.md §3.1, D-0045): as
    /// ``format(_:spellings:)``, except that a Yiddish word whose official spelling is a keyword's
    /// Yiddish word (``KeywordRow/yiddish``, exact scalars) is never rewritten, so formatting never
    /// turns a name into a keyword; except when the word as written is that keyword's word with
    /// its ligatures in two letters (``isTwoLetterSpelling(_:of:)``, D-0141, D-0152 item 3), which
    /// is rewritten like any other variant. Unless its token is backticked, each such word is listed in
    /// ``FormattedModeB/keywordVariants`` (input order); in backticks it is neither rewritten nor
    /// listed. Every other variant is rewritten as before, inside backticks too.
    public static func format(
        _ text: String, spellings: SpellingTable, keywords: KeywordTable
    ) throws(ModeBError) -> FormattedModeB {
        let repaired = try lexForFormatting(text, strict: !spellings.isSpelling)
        let spelled = spell(repaired.lexed.tokens, spellings: spellings, keywords: keywords)
        let formatted = annotate(spelled.bareTokens)
        let names = fileNames(input: text, repaired: repaired, spelled: spelled, spellings: spellings, keywords: keywords)
        return FormattedModeB(
            text: formatted,
            changes: spelled.changes.map { FormatChange(kind: $0.kind, position: repaired.inputPosition(of: $0.position)) },
            keywordVariants: spelled.keywordVariants.map {
                var variant = $0
                variant.position = repaired.inputPosition(of: $0.position)
                return variant
            },
            removed: repaired.removed,
            names: names)
    }

    /// One spelling of a name in one file: what ``joinedNames(in:)`` compares.
    struct NameSpelling: Sendable {
        var written: [Unicode.Scalar]
        /// Token indices (among the tokens that are not markers) and the input position of the
        /// name there.
        var places: [(token: Int, position: TextPosition)]
        /// Nothing removed, already normalized, final letters right: the build takes it as typed.
        var acceptedByTheBuild: Bool
    }

    /// Every name of one file by the spelling the result writes it in: for each official spelling
    /// (in input order of first use) the different spellings of the input. A word that comes out
    /// as a keyword's word outside backticks (alone, or with the `#` directly before it) is left
    /// out: that is the keyword typed another way (D-0152 item 3).
    struct FileNames: Sendable {
        var order: [[Unicode.Scalar]] = []
        var groups: [[Unicode.Scalar]: [NameSpelling]] = [:]
        var tokenCount = 0
        var keywords: KeywordTable?
    }

    static func fileNames(
        input text: String, repaired: RepairedLexing, spelled: Spelled, spellings: SpellingTable, keywords: KeywordTable
    ) -> FileNames {
        let tokens = repaired.lexed.tokens.filter { $0.kind != .marker }
        var names = FileNames(tokenCount: tokens.count, keywords: keywords)
        guard tokens.count == spelled.bareTokens.count else { return names }
        let input = Array(text.unicodeScalars)
        var keywordWords = Set<[Unicode.Scalar]>()
        for row in keywords.rows { keywordWords.insert(Array(row.yiddish.unicodeScalars)) }
        func bare(_ scalars: [Unicode.Scalar]) -> (name: [Unicode.Scalar], backticked: Bool) {
            if scalars.count >= 2, scalars.first == "`", scalars.last == "`" { return (Array(scalars.dropFirst().dropLast()), true) }
            return (scalars, false)
        }
        for (k, token) in tokens.enumerated() where token.kind == .word && token.range.end.offset > token.range.start.offset {
            let from = repaired.inputOffsets[token.range.start.offset]
            let to = repaired.inputOffsets[token.range.end.offset - 1] + 1
            let written = bare(Array(input[from..<to]))
            let official = bare(Array(spelled.bareTokens[k].text.unicodeScalars))
            if !official.backticked {
                if keywordWords.contains(official.name) { continue }
                if k > 0, tokens[k - 1].kind == .punctuation, Array(tokens[k - 1].text.unicodeScalars) == ["#"],
                    tokens[k - 1].range.end.offset == token.range.start.offset, keywordWords.contains(["#"] + official.name)
                {
                    continue
                }
            }
            let start = repaired.inputPositions[from]
            // The name starts after the opening backtick.
            let position =
                written.backticked
                ? TextPosition(offset: start.offset + 1, utf8Offset: start.utf8Offset + 1, line: start.line, column: start.column + 1)
                : start
            if names.groups[official.name] == nil { names.order.append(official.name) }
            if let index = names.groups[official.name]?.firstIndex(where: { $0.written == written.name }) {
                names.groups[official.name]![index].places.append((k, position))
            } else {
                let lexedName = bare(Array(token.text.unicodeScalars)).name
                let accepted =
                    lexedName == written.name && spellWord(lexedName, spellings: .none).scalars == lexedName
                    && !HebrewText.wordRanges(lexedName).contains { range in
                        let typed = Array(lexedName[range])
                        guard let final = finalForm(typed) else { return false }
                        return spellings.official(forVariantScalars: final).map { Array($0.unicodeScalars) != typed } ?? true
                    }
                names.groups[official.name, default: []].append(
                    NameSpelling(written: written.name, places: [(k, position)], acceptedByTheBuild: accepted))
            }
        }
        return names
    }

    /// The names that differ in the inputs and that the results write alike (D-0158 item 2), over
    /// the files of one `gikh fmt` call taken as one program (D-0160 item 3). A name is a whole
    /// `word` token, compared without its backticks, wherever it stands in whichever file: scopes
    /// are not looked at. Two spellings that come out alike are two names when
    ///
    /// - both are declared (a variable, function, type, case, parameter, label, …, as
    ///   ``ModeBParser`` reads the formatted text), in one file or in two, or
    /// - both are spellings the build accepts (they differ by a recorded variant only), so a
    ///   program that builds today may hold both, declared anywhere.
    ///
    /// A spelling that is only used, and that the build refuses as written (an invisible character
    /// inside it, a last letter not in final form, a presentation form), is the same name typed
    /// carelessly: it is put right, as before. Each place carries the `file` label given. Results
    /// of ``format(_:spellings:)`` (no keyword table) take no part.
    public static func joinedNames(in files: [(file: String?, result: FormattedModeB)]) -> [JoinedNames] {
        struct Spelling {
            var written: [Unicode.Scalar]
            var accepted: Bool
            var places: [(file: Int, token: Int, position: TextPosition)]
        }
        var order: [[Unicode.Scalar]] = []
        var groups: [[Unicode.Scalar]: [Spelling]] = [:]
        for (f, entry) in files.enumerated() {
            guard let names = entry.result.names else { continue }
            for official in names.order {
                if groups[official] == nil { order.append(official) }
                for spelling in names.groups[official] ?? [] {
                    let places = spelling.places.map { (file: f, token: $0.token, position: $0.position) }
                    if let index = groups[official]?.firstIndex(where: { $0.written == spelling.written }) {
                        groups[official]![index].places.append(contentsOf: places)
                        // The same scalars are accepted by the build in every file or in none.
                    } else {
                        groups[official, default: []].append(
                            Spelling(written: spelling.written, accepted: spelling.acceptedByTheBuild, places: places))
                    }
                }
            }
        }
        let candidates = order.filter { (groups[$0]?.count ?? 0) >= 2 }
        guard !candidates.isEmpty else { return [] }

        // The declarations of each file that holds a candidate, as token indices (fmt keeps the
        // order and number of the tokens that are not markers).
        var declared: [Int: Set<Int>] = [:]
        func isDeclared(_ place: (file: Int, token: Int, position: TextPosition)) -> Bool {
            if declared[place.file] == nil {
                var found = Set<Int>()
                let result = files[place.file].result
                if let names = result.names, let keywords = names.keywords,
                    let parsed = try? ModeBParser.parse(result.text, keywords: keywords),
                    let relexed = try? lexer.lex(result.text).tokens.filter({ $0.kind != .marker }),
                    relexed.count == names.tokenCount
                {
                    var indexAtOffset: [Int: Int] = [:]
                    for (k, token) in relexed.enumerated() where token.kind == .word { indexAtOffset[token.range.start.offset] = k }
                    for name in parsed.names where name.occurrence == .declaration {
                        if let k = indexAtOffset[name.range.start.offset] { found.insert(k) }
                    }
                }
                declared[place.file] = found
            }
            return declared[place.file]?.contains(place.token) ?? false
        }
        var result: [JoinedNames] = []
        for official in candidates {
            let spellings = groups[official] ?? []
            let declaredPlace = spellings.map { spelling in spelling.places.first(where: isDeclared) }
            let declaredCount = declaredPlace.filter { $0 != nil }.count
            let acceptedCount = spellings.filter(\.accepted).count
            var places: [JoinedNames.Place] = []
            for (index, spelling) in spellings.enumerated()
            where (declaredCount >= 2 && declaredPlace[index] != nil) || (acceptedCount >= 2 && spelling.accepted) {
                let place = declaredPlace[index] ?? spelling.places[0]
                places.append(
                    JoinedNames.Place(
                        written: HebrewText.string(spelling.written), position: place.position, file: files[place.file].file))
            }
            if places.count >= 2 { result.append(JoinedNames(official: HebrewText.string(official), places: places)) }
        }
        return result
    }

    /// Step 1 of fmt. Strict (the build form): the lexer's errors as they are. Otherwise an
    /// invisible format character inside a name (a bidi marker or a character the lexer forbids in
    /// code, with a scalar of the same word on each side of it) is deleted and recorded, and the
    /// text without those characters is lexed; anywhere else such a character is the error it was.
    static func lexForFormatting(_ text: String, strict: Bool) throws(ModeBError) -> RepairedLexing {
        let input = Array(text.unicodeScalars)
        let inputPositions = ModeBCharacters.positions(input)
        if strict {
            return RepairedLexing(
                lexed: try lexer.lex(text), removed: [], inputOffsets: Array(0...input.count), inputPositions: inputPositions)
        }
        var core = ModeBLexerCore(text: text, mode: .lex(emptyKeywords), repairingNames: true)
        try core.run()
        if core.nameRepairs.isEmpty {
            return RepairedLexing(
                lexed: LexedModeB(source: text, tokens: core.tokens, output: String(core.output)), removed: [],
                inputOffsets: Array(0...input.count), inputPositions: inputPositions)
        }
        let dropped = Set(core.nameRepairs)
        var kept: [Unicode.Scalar] = []
        var inputOffsets: [Int] = []
        for (offset, scalar) in input.enumerated() where !dropped.contains(offset) {
            kept.append(scalar)
            inputOffsets.append(offset)
        }
        inputOffsets.append(input.count)
        let removed = dropped.sorted().map { RemovedMarker(marker: input[$0], position: inputPositions[$0]) }
        do {
            return RepairedLexing(
                lexed: try lexer.lex(HebrewText.string(kept)), removed: removed, inputOffsets: inputOffsets,
                inputPositions: inputPositions)
        } catch {
            throw error.mappingPosition { inputPositions[inputOffsets[$0.offset]] }
        }
    }

    // MARK: The lexer of fmt (§2.9)

    /// The keyword table fmt lexes with: empty, so markers and spellings never depend on which
    /// words are keywords, and rewriting a spelling never changes the token structure.
    static let emptyKeywords: KeywordTable = {
        do {
            return try KeywordTable(rows: [])
        } catch {
            preconditionFailure("the empty keyword table is invalid: \(error)")
        }
    }()

    static let lexer = ModeBLexer(keywords: emptyKeywords)

    // MARK: Step 2: spelling (§3)

    /// The tokens without markers, every word spelled, and the changes made (positions in the
    /// lexed text).
    struct Spelled {
        var bareTokens: [ModeBToken]
        var changes: [FormatChange]
        /// The keyword variants left as written, outside backticks (empty without a keyword
        /// table).
        var keywordVariants: [KeywordVariant] = []
    }

    /// Step 2. With `keywords`, a Yiddish word whose official spelling is a keyword's word is
    /// left as written and, outside backticks, listed (D-0045), unless it is the two-letter
    /// spelling of that word's ligatures (D-0152 item 3); without, every variant is rewritten.
    static func spell(_ tokens: [ModeBToken], spellings: SpellingTable, keywords: KeywordTable? = nil) -> Spelled {
        var keywordWords: [[Unicode.Scalar]: String] = [:]
        for row in keywords?.rows ?? [] {
            keywordWords[Array(row.yiddish.unicodeScalars)] = row.english
        }
        var bare: [ModeBToken] = []
        bare.reserveCapacity(tokens.count)
        var changes: [FormatChange] = []
        var keywordVariants: [KeywordVariant] = []
        for (k, var token) in tokens.enumerated() where token.kind != .marker {
            if token.kind == .word, keywords != nil, k > 0, let found = hashKeywordVariant(
                token, after: tokens[k - 1], spellings: spellings, keywordWords: keywordWords)
            {
                // D-0049, checked before D-0045's rule: the whole name stays as written.
                keywordVariants.append(found)
                bare.append(token)
                continue
            }
            if token.kind == .word {
                let scalars = Array(token.text.unicodeScalars)
                let start = token.range.start
                // A word never holds a line end: the position moves along the line.
                func position(_ index: Int) -> TextPosition {
                    let utf8 = scalars[..<index].reduce(0) { $0 + UTF8.width($1) }
                    return TextPosition(
                        offset: start.offset + index, utf8Offset: start.utf8Offset + utf8, line: start.line,
                        column: start.column + index)
                }
                let word = spellWord(scalars, spellings: spellings, keywordWords: keywordWords)
                for (index, kind) in word.changes {
                    changes.append(FormatChange(kind: kind, position: position(index)))
                }
                if scalars.first != "`" {
                    for kept in word.keywordVariants {
                        keywordVariants.append(
                            KeywordVariant(
                                variant: kept.variant, official: kept.official, keyword: kept.keyword,
                                position: position(kept.index),
                                message: KeywordVariant.message(
                                    variant: kept.variant, official: kept.official, keyword: kept.keyword)))
                    }
                }
                if !word.changes.isEmpty {
                    token.text = HebrewText.string(word.scalars)
                }
            }
            bare.append(token)
        }
        return Spelled(bareTokens: bare, changes: changes, keywordVariants: keywordVariants)
    }

    /// D-0049: `name` is the word token directly after the `#` token `pound` (nothing between
    /// them). If `#` + the name with every recorded variant rewritten (and normalized) is exactly a
    /// `#` keyword row's Yiddish text, and `#` + the name as written is not, the name is a keyword
    /// variant: `variant` is `#` + the name as written, `official` and `keyword` the row's texts
    /// (with `#`), the position the `#`'s. A backticked name is never one, and neither is the
    /// two-letter spelling of the row's ligatures (D-0152 item 3: it is rewritten word by word).
    static func hashKeywordVariant(
        _ name: ModeBToken, after pound: ModeBToken, spellings: SpellingTable,
        keywordWords: [[Unicode.Scalar]: String]
    ) -> KeywordVariant? {
        guard pound.kind == .punctuation, Array(pound.text.unicodeScalars) == ["#"],
            pound.range.end.offset == name.range.start.offset
        else { return nil }
        let scalars = Array(name.text.unicodeScalars)
        guard scalars.first != "`" else { return nil }
        let rewritten: [Unicode.Scalar] = ["#"] + spellWord(scalars, spellings: spellings).scalars
        let written: [Unicode.Scalar] = ["#"] + scalars
        guard rewritten != written, let english = keywordWords[rewritten],
            !isTwoLetterSpelling(written, of: rewritten),
            !(spellings.isSpelling && isTwoLetterSpellingOrSame(withFinalForms(written), of: rewritten))
        else { return nil }
        let variant = HebrewText.string(written)
        let official = HebrewText.string(rewritten)
        return KeywordVariant(
            variant: variant, official: official, keyword: english, position: pound.range.start,
            message: KeywordVariant.message(variant: variant, official: official, keyword: english))
    }

    /// One word normalized and its variants rewritten, with the changes as (scalar index in the
    /// input word, kind), ordered by index and then by kind (presentation form, mark order,
    /// variant). A variant whose official spelling is a key of `keywordWords` (a keyword's Yiddish
    /// word → its English word) is not rewritten but returned in `keywordVariants`, unless it is
    /// the two-letter spelling of that word's ligatures.
    static func spellWord(
        _ input: [Unicode.Scalar], spellings: SpellingTable, keywordWords: [[Unicode.Scalar]: String] = [:]
    ) -> (
        scalars: [Unicode.Scalar], changes: [(Int, FormatChange.Kind)],
        keywordVariants: [(index: Int, variant: String, official: String, keyword: String)]
    ) {
        var keywordVariants: [(index: Int, variant: String, official: String, keyword: String)] = []
        var changes: [(index: Int, rank: Int, kind: FormatChange.Kind)] = []

        // Presentation forms, decomposed one scalar at a time; `origin` maps each decomposed
        // scalar back to the input scalar it came from.
        var decomposed: [Unicode.Scalar] = []
        var origin: [Int] = []
        for (i, scalar) in input.enumerated() {
            if (0xFB1D...0xFB4E).contains(scalar.value) {
                let stored = Array(Orthography.normalize(String(scalar)).unicodeScalars)
                if stored != [scalar] {
                    changes.append((i, 0, .presentationForm(scalar: scalar, storedForm: stored)))
                }
                decomposed.append(contentsOf: stored)
                origin.append(contentsOf: repeatElement(i, count: stored.count))
            } else {
                decomposed.append(scalar)
                origin.append(i)
            }
        }

        // Mark order: each mark run after a letter that is not in canonical order (the runs
        // `Orthography.normalize` sorts). Reported at the letter.
        var i = 0
        while i < decomposed.count {
            guard HebrewText.isLetter(decomposed[i]) else {
                i += 1
                continue
            }
            var end = i + 1
            while end < decomposed.count, combiningClass(decomposed[end]) != 0 { end += 1 }
            let classes = decomposed[(i + 1)..<end].map(combiningClass)
            if zip(classes, classes.dropFirst()).contains(where: { $0 > $1 }) {
                changes.append((origin[i], 1, .markOrder))
            }
            i = max(end, i + 1)
        }

        // Normalization only reorders marks inside a run, so letters keep their index and
        // `origin` still holds for every word start.
        let normalized = Array(Orthography.normalize(HebrewText.string(input)).unicodeScalars)
        var output: [Unicode.Scalar] = []
        output.reserveCapacity(normalized.count)
        var copied = 0
        for range in HebrewText.wordRanges(normalized) {
            let typed = Array(normalized[range])
            var variant = typed
            var official: String
            if let recorded = spellings.official(forVariantScalars: typed) {
                official = recorded
            } else if spellings.isSpelling, let final = finalForm(typed) {
                // D-0144 item 1: the last letter takes its final form, unless the word's official
                // spelling is non-final (the table then maps the final typing back to it).
                if let recorded = spellings.official(forVariantScalars: final) {
                    if Array(recorded.unicodeScalars) == typed { continue }
                    // The non-final typing of a recorded variant.
                    variant = final
                    official = recorded
                } else {
                    official = HebrewText.string(final)
                }
            } else {
                continue
            }
            if let keyword = keywordWords[Array(official.unicodeScalars)], spellings.official(forVariantScalars: variant) != nil,
                !isTwoLetterSpelling(variant, of: Array(official.unicodeScalars))
            {
                keywordVariants.append(
                    (origin[range.lowerBound], HebrewText.string(typed), official, keyword))
                continue
            }
            output.append(contentsOf: normalized[copied..<range.lowerBound])
            output.append(contentsOf: official.unicodeScalars)
            copied = range.upperBound
            changes.append(
                (origin[range.lowerBound], 2,
                 .spellingVariant(variant: HebrewText.string(typed), official: official)))
        }
        output.append(contentsOf: normalized[copied...])

        changes.sort { ($0.index, $0.rank) < ($1.index, $1.rank) }
        return (output, changes.map { ($0.index, $0.kind) }, keywordVariants)
    }

    /// The digraphs of `word` written as the ligatures (D-0141), greedily from the left:
    /// וו → װ, וי → ױ, יי → ײ. A letter that carries a mark is never the first half of a pair, and
    /// the second half may carry only a pasekh, on a yud after a yud (ייַ → ײַ); so ייִ, ויִ and
    /// ווּ keep their pointed letter. The same rule as `tools/respell/spelling.py`.
    static func writingLigatures(_ word: [Unicode.Scalar]) -> [Unicode.Scalar] {
        let vav: Unicode.Scalar = "\u{05D5}"
        let yud: Unicode.Scalar = "\u{05D9}"
        let pasekh: Unicode.Scalar = "\u{05B7}"
        var output: [Unicode.Scalar] = []
        output.reserveCapacity(word.count)
        var i = 0
        while i < word.count {
            let first = word[i]
            if (first == vav || first == yud), i + 1 < word.count {
                let second = word[i + 1]
                let after: Unicode.Scalar? = i + 2 < word.count ? word[i + 2] : nil
                let afterIsMark = after.map(HebrewText.isMark) ?? false
                if first == vav, second == vav, !afterIsMark {
                    output.append("\u{05F0}")
                    i += 2
                    continue
                }
                if first == vav, second == yud, !afterIsMark {
                    output.append("\u{05F1}")
                    i += 2
                    continue
                }
                if first == yud, second == yud {
                    let marksEnd = word[(i + 2)...].firstIndex { !HebrewText.isMark($0) } ?? word.count
                    let marks = Array(word[(i + 2)..<marksEnd])
                    if marks.isEmpty || marks == [pasekh] {
                        output.append("\u{05F2}")
                        output.append(contentsOf: marks)
                        i = marksEnd
                        continue
                    }
                }
            }
            output.append(first)
            i += 1
        }
        return output
    }

    /// `word` (one Yiddish word, as ``HebrewText/wordRanges(_:)`` finds it) with its last letter in
    /// the final form (D-0144 item 1), or nil if nothing changes: the last scalar is no bare
    /// כ מ נ פ צ (a letter that carries a point has no final form), or the word has one letter
    /// only (D-0156 item 1: a lone letter is the letter itself).
    static func finalForm(_ word: [Unicode.Scalar]) -> [Unicode.Scalar]? {
        guard let last = word.last, let final = Orthography.nonFinalToFinal[last.value],
            word.dropLast().contains(where: HebrewText.isLetter)
        else { return nil }
        var result = word
        result[result.count - 1] = Unicode.Scalar(final)!
        return result
    }

    /// Every Yiddish word of `name` with ``finalForm(_:)`` applied.
    static func withFinalForms(_ name: [Unicode.Scalar]) -> [Unicode.Scalar] {
        var result = name
        for range in HebrewText.wordRanges(name) {
            if let final = finalForm(Array(name[range])) { result.replaceSubrange(range, with: final) }
        }
        return result
    }

    private static func isTwoLetterSpellingOrSame(_ variant: [Unicode.Scalar], of official: [Unicode.Scalar]) -> Bool {
        variant == official || writingLigatures(variant) == official
    }

    /// Whether `variant` is `official` with one or more of its ligatures written as two letters
    /// (D-0141, D-0152 item 3): the one kind of keyword variant fmt rewrites.
    static func isTwoLetterSpelling(_ variant: [Unicode.Scalar], of official: [Unicode.Scalar]) -> Bool {
        variant != official && writingLigatures(variant) == official
    }

    private static func combiningClass(_ scalar: Unicode.Scalar) -> UInt8 {
        scalar.properties.canonicalCombiningClass.rawValue
    }

    // MARK: Step 3: the annotator (§2.3, §2.9)

    /// The right-to-left script ranges of §2.5.
    private static let rightToLeftRanges: [ClosedRange<UInt32>] = [
        0x0590...0x08FF, 0xFB1D...0xFDFF, 0xFE70...0xFEFF, 0x10800...0x10FFF, 0x1E800...0x1EFFF,
    ]

    /// A left-to-right letter (§2.5): Alphabetic and not in a right-to-left script range.
    static func isLeftToRightLetter(_ scalar: Unicode.Scalar) -> Bool {
        scalar.properties.isAlphabetic && !rightToLeftRanges.contains { $0.contains(scalar.value) }
    }

    /// A `word` token with at least one left-to-right letter.
    static func isLeftToRightWord(_ token: ModeBToken) -> Bool {
        token.kind == .word && token.text.unicodeScalars.contains(where: isLeftToRightLetter)
    }

    private static func containsLineEnd(_ text: String) -> Bool {
        text.unicodeScalars.contains(where: ModeBCharacters.isLineEnd)
    }

    /// Writes `tokens` (no `marker` token among them) with the markers of the rule.
    static func annotate(_ tokens: [ModeBToken]) -> String {
        var out = String.UnicodeScalarView()
        var atLineStart = true
        var isolateOpen = false
        var depth = 0

        func write(_ text: String) { out.append(contentsOf: text.unicodeScalars) }
        // A3: the line isolate opens before the first token of a line's code.
        func open() {
            if depth == 0 && !isolateOpen {
                out.append(BidiMarker.rli)
                isolateOpen = true
            }
        }

        var k = 0
        while k < tokens.count {
            let token = tokens[k]
            defer { k += 1 }
            if depth == 0 && atLineStart {
                // A1, A2.
                out.append(BidiMarker.rlm)
                atLineStart = false
                if token.kind == .whitespace {
                    write(token.text)
                    continue
                }
            }
            switch token.kind {
            case .newline:
                // A4.
                if depth == 0 && isolateOpen { out.append(BidiMarker.pdi) }
                isolateOpen = false
                write(token.text)
                if depth == 0 { atLineStart = true }
            case .whitespace:
                // A4: trailing whitespace stays outside the isolate.
                let next = k + 1 < tokens.count ? tokens[k + 1] : nil
                if depth == 0 && isolateOpen && (next == nil || next?.kind == .newline) {
                    out.append(BidiMarker.pdi)
                    isolateOpen = false
                }
                write(token.text)
            case .stringOpen:
                // B1.
                open()
                out.append(BidiMarker.fsi)
                write(token.text)
                depth += 1
            case .stringClose:
                // B2.
                write(token.text)
                out.append(BidiMarker.pdi)
                depth -= 1
            case .punctuation where isPoundOrAt(token) && k + 1 < tokens.count && isLeftToRightWord(tokens[k + 1]):
                // C2: `#` or `@` joins the left-to-right word written directly after it.
                open()
                out.append(BidiMarker.lri)
                write(token.text)
                write(tokens[k + 1].text)
                out.append(BidiMarker.pdi)
                k += 1
            case .word where isLeftToRightWord(token):
                // C1.
                open()
                out.append(BidiMarker.lri)
                write(token.text)
                out.append(BidiMarker.pdi)
            case .lineComment:
                // A5: the paragraph ends right after the comment and closes the isolate.
                open()
                write(token.text)
                isolateOpen = false
            case .regex:
                // C3, A5.
                open()
                out.append(BidiMarker.lri)
                write(token.text)
                out.append(BidiMarker.pdi)
                if containsLineEnd(token.text) { isolateOpen = false }
            case .stringText, .interpolationOpen, .interpolationClose:
                // Inside a string: never a line marker.
                write(token.text)
                if containsLineEnd(token.text) { isolateOpen = false }
            default:
                open()
                write(token.text)
                if containsLineEnd(token.text) { isolateOpen = false }
            }
        }
        // A4 at the end of the text.
        if depth == 0 && isolateOpen { out.append(BidiMarker.pdi) }
        return String(out)
    }

    private static func isPoundOrAt(_ token: ModeBToken) -> Bool {
        let scalars = Array(token.text.unicodeScalars)
        return scalars == ["#"] || scalars == ["@"]
    }
}

/// What the build tools accept (docs/fmt-and-verify.md, "The build tools: build form").
public enum BuildForm {

    /// Nil if `text` has exactly the scalars of `ModeBFormatter.format(text, spellings: .none).text`;
    /// otherwise the position, in `text`, of the first scalar where the two differ (the end of
    /// `text` if it is a prefix of the other). Throws what `format` throws.
    public static func firstDifference(_ text: String) throws(ModeBError) -> TextPosition? {
        let formatted = try ModeBFormatter.format(text, spellings: .none).text
        let given = Array(text.unicodeScalars)
        let wanted = Array(formatted.unicodeScalars)
        if given == wanted { return nil }
        var index = 0
        while index < given.count, index < wanted.count, given[index] == wanted[index] { index += 1 }
        return ModeBCharacters.positions(given)[index]
    }

    /// A word of a name or keyword that is not in its official final form (D-0158 item 1).
    public struct WordNotInFinalForm: Hashable, Sendable {
        /// The word as written, e.g. `נעצ`.
        public var written: String
        /// Its official form, e.g. `נעץ`.
        public var official: String
        /// The position of the word's first scalar in the text (where `gikh verify` reports it).
        public var position: TextPosition
    }

    /// The first Yiddish word in the code of `text` (names, keyword words, backticked words, the
    /// word after `#`, interpolations included; never string text, comments or regex literals) that
    /// has two letters or more and ends in a bare כ מ נ פ צ, unless it is exactly the official
    /// spelling of an entry marked `non-final: true` (D-0144 item 1, D-0158 item 1); or that is such
    /// an entry's word typed with a final letter. Nil if there is none. A word of one letter keeps
    /// its letter (D-0156 item 1).
    ///
    /// `marks` is the spelling table `gikh fmt` formats with (the compiled one for the build
    /// tools); a table generated from the lexicon holds, for each marked entry, the row (the word
    /// typed with a final letter → the word as the entry spells it). The check is `fmt`'s own
    /// step 2 with `marks` and `keywords` (D-0160 item 1): a word is refused only if `fmt` would
    /// rewrite it, and `official` is what `fmt` writes; so a recorded variant of a keyword's word
    /// that `fmt` keeps as a name is accepted, and a recorded variant that ends in a bare letter
    /// is refused with its recorded official spelling. The build form still rewrites nothing:
    /// this is a refusal, not a repair. Throws the lexer's error.
    public static func firstWordNotInFinalForm(
        _ text: String, marks: SpellingTable = .compiled, keywords: KeywordTable = .compiled
    ) throws(ModeBError) -> WordNotInFinalForm? {
        // Exactly what `gikh fmt` would do with each word (D-0160 item 1): the same step 2, with
        // the same tables. Only its rewrites of a last letter are refused here; a word it leaves
        // (a keyword's recorded variant kept as a name) is not, and the official form named is
        // the one it writes (`טיפּ` for the recorded variant `טיפ`, not `טיף`).
        let tokens = try ModeBFormatter.lexer.lex(text).tokens
        for change in ModeBFormatter.spell(tokens, spellings: marks, keywords: keywords).changes {
            guard case .spellingVariant(let variant, let official) = change.kind else { continue }
            let typed = Array(variant.unicodeScalars)
            guard ModeBFormatter.finalForm(typed) != nil || ModeBFormatter.finalForm(Array(official.unicodeScalars)) == typed
            else { continue }
            return WordNotInFinalForm(written: variant, official: official, position: change.position)
        }
        return nil
    }

    /// `<input>:<line>:<column>: error: "נעצ" is not in its official form "נעץ" (the last letter
    /// of a word takes its final form unless its lexicon entry is marked non-final); run: gikh fmt
    /// <input>` (no line end).
    public static func errorLine(input: String, word: WordNotInFinalForm) -> String {
        "\(input):\(word.position.line):\(word.position.column): error: \"\(word.written)\" is not in its official form "
            + "\"\(word.official)\" (the last letter of a word takes its final form unless its lexicon entry is marked non-final); "
            + "run: gikh fmt \(input)"
    }

    /// `<input>:<line>:<column>: error: this file is not in gikh fmt form; run: gikh fmt <input>`
    /// (no line end).
    public static func errorLine(input: String, position: TextPosition) -> String {
        "\(input):\(position.line):\(position.column): error: this file is not in gikh fmt form; run: gikh fmt \(input)"
    }
}
