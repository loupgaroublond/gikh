// Internal: A→B (docs/a-to-b.md §4). Token replacement over the original text: the two rewrites
// (§4.1), the slash flip, keyword tokens to dictionary 1 (§4.4), names to Yiddish (§4.2), the
// dictionary-3 additions (§5.2), and `fmt` (§4.6). swift-syntax never appears in the public API.

import SwiftParser
import SwiftParserDiagnostics
import SwiftSyntax

enum AToBConverter {

    static func transpile(_ modeA: String, module: String, dictionaries: ABDictionaries) throws(ABError) -> AToBResult {
        let original = Array(modeA.unicodeScalars)
        let originalPositions = ModeBCharacters.positions(original)

        // 1. Parse; a syntax error refuses the file.
        let originalTree = Parser.parse(source: modeA)
        if let diagnostic = ParseDiagnosticsGenerator.diagnostics(for: originalTree).first {
            let scalarAt = scalarIndexByUTF8(originalPositions)
            let offset = scalarAt[diagnostic.position.utf8Offset] ?? original.count
            throw .modeASyntax(message: diagnostic.message, position: originalPositions[offset])
        }

        // 2. The rewrites, each with its warning at the original position.
        let rewrite = Rewrites.compute(originalTree, scalars: original, positions: originalPositions)
        let text: [Unicode.Scalar]
        let tree: SourceFileSyntax
        if rewrite.edits.isEmpty {
            text = original
            tree = originalTree
        } else {
            text = rewrite.apply(to: original)
            tree = Parser.parse(source: HebrewText.string(text))
        }
        // Rewritten scalar offset → original scalar offset (inserted scalars map to the edit point).
        let origin = rewrite.originMap(originalCount: original.count)

        // 3. The slash flip (scalar for scalar, so token offsets stay valid).
        let flipped: [Unicode.Scalar]
        do {
            flipped = Array(try SlashFlip.toModeB(HebrewText.string(text)).unicodeScalars)
        } catch {
            throw .slashes(error)
        }

        // 4. Keyword and name tokens.
        var pass = TokenPass(dictionaries: dictionaries, positions: ModeBCharacters.positions(text))
        pass.run(tree)
        var warnings = rewrite.warnings
        for (offset, kind) in pass.warnings {
            warnings.append((origin[offset], ABWarning(kind: kind, position: originalPositions[origin[offset]])))
        }
        // Input order; the rewrite warnings come first at the same place (stable sort).
        let ordered = warnings.enumerated().sorted { ($0.element.0, $0.offset) < ($1.element.0, $1.offset) }.map(\.element.1)

        // 5. Dictionary 3: declarations whose Yiddish does not give their English back by words.
        let additions = pass.additions(tree: tree, module: module)

        var result = String.UnicodeScalarView()
        var copied = 0
        for replacement in pass.replacements.sorted(by: { $0.range.lowerBound < $1.range.lowerBound }) {
            result.append(contentsOf: flipped[copied..<replacement.range.lowerBound])
            result.append(contentsOf: replacement.text.unicodeScalars)
            copied = replacement.range.upperBound
        }
        result.append(contentsOf: flipped[copied...])

        // 6. Keyword-aware fmt (D-0051 item 2): a keyword's variant left in a name stays as written
        // and is reported. The report is fmt's of the output itself (fmt is idempotent), so its
        // positions are where `verify` of the output puts them, markers counted.
        let formatted: FormattedModeB
        let variants: [KeywordVariant]
        do {
            formatted = try ModeBFormatter.format(
                String(result), spellings: dictionaries.spellings, keywords: dictionaries.keywords)
            variants =
                formatted.keywordVariants.isEmpty
                ? []
                : try ModeBFormatter.format(
                    formatted.text, spellings: dictionaries.spellings, keywords: dictionaries.keywords
                ).keywordVariants
        } catch {
            throw .slashes(error)
        }
        return AToBResult(
            text: formatted.text, warnings: ordered, untranslatedWords: pass.untranslatedWords,
            projectAdditions: additions, keywordVariants: variants)
    }

    static func scalarIndexByUTF8(_ positions: [TextPosition]) -> [Int: Int] {
        var result: [Int: Int] = [:]
        for position in positions { result[position.utf8Offset] = position.offset }
        return result
    }

    // MARK: The two rewrites (§4.1)

    struct Rewrites {
        struct Edit {
            /// Original scalar offset; `removed` scalars from there are replaced by `inserted`.
            var offset: Int
            var removed: Int
            var inserted: [Unicode.Scalar]
        }
        var edits: [Edit] = []
        /// (original scalar offset, warning).
        var warnings: [(Int, ABWarning)] = []

        static func compute(_ tree: SourceFileSyntax, scalars: [Unicode.Scalar], positions: [TextPosition]) -> Rewrites {
            final class Visitor: SyntaxVisitor {
                var regexes: [RegexLiteralExprSyntax] = []
                var segments: [(segment: StringSegmentSyntax, pounds: Int)] = []
                override func visit(_ node: RegexLiteralExprSyntax) -> SyntaxVisitorContinueKind {
                    regexes.append(node)
                    return .skipChildren
                }
                override func visit(_ node: StringLiteralExprSyntax) -> SyntaxVisitorContinueKind {
                    let pounds = node.openingPounds?.text.unicodeScalars.count ?? 0
                    for segment in node.segments {
                        if let text = segment.as(StringSegmentSyntax.self) { segments.append((text, pounds)) }
                    }
                    return .visitChildren
                }
            }
            let visitor = Visitor(viewMode: .sourceAccurate)
            visitor.walk(tree)
            let scalarAt = AToBConverter.scalarIndexByUTF8(positions)
            var result = Rewrites()

            for regex in visitor.regexes where regex.openingPounds == nil {
                guard let open = scalarAt[regex.openingSlash.positionAfterSkippingLeadingTrivia.utf8Offset],
                    let close = scalarAt[regex.closingSlash.endPositionBeforeTrailingTrivia.utf8Offset]
                else { continue }
                result.edits.append(Edit(offset: open, removed: 0, inserted: ["#"]))
                result.edits.append(Edit(offset: close, removed: 0, inserted: ["#"]))
                result.warnings.append((open, ABWarning(kind: .bareRegexRewritten, position: positions[open])))
            }
            for (segment, pounds) in visitor.segments {
                guard let start = scalarAt[segment.content.positionAfterSkippingLeadingTrivia.utf8Offset] else { continue }
                let count = segment.content.text.unicodeScalars.count
                var i = start
                while i < start + count {
                    if scalars[i] == "/" {
                        var j = i + 1
                        while j < start + count, scalars[j] == "#", j - i - 1 < pounds { j += 1 }
                        if j - i - 1 == pounds, j < start + count, scalars[j] == "(" {
                            let replacement = "\\" + String(repeating: "#", count: pounds) + "u{2F}"
                            result.edits.append(Edit(offset: i, removed: 1, inserted: Array(replacement.unicodeScalars)))
                            result.warnings.append((i, ABWarning(kind: .slashParenRewritten, position: positions[i])))
                        }
                    }
                    i += 1
                }
            }
            result.edits.sort { $0.offset < $1.offset }
            return result
        }

        func apply(to scalars: [Unicode.Scalar]) -> [Unicode.Scalar] {
            var result: [Unicode.Scalar] = []
            var copied = 0
            for edit in edits {
                result += scalars[copied..<edit.offset]
                result += edit.inserted
                copied = edit.offset + edit.removed
            }
            result += scalars[copied...]
            return result
        }

        /// For each scalar offset of the rewritten text (and its end), the original offset.
        func originMap(originalCount: Int) -> [Int] {
            var map: [Int] = []
            var copied = 0
            for edit in edits {
                map += Array(copied..<edit.offset)
                map += Array(repeating: edit.offset, count: edit.inserted.count)
                copied = edit.offset + edit.removed
            }
            map += Array(copied...originalCount)
            return map
        }
    }

    // MARK: Keyword and name tokens (§4.2, §4.4)

    struct Replacement {
        /// Scalar offsets in the rewritten (and flipped) text.
        var range: Range<Int>
        var text: String
    }

    struct TokenPass {
        let dictionaries: ABDictionaries
        let positions: [TextPosition]
        let scalarAt: [Int: Int]
        let converter: NameConverter
        let entries: ABEntryIndex
        let words: ABWords
        let spelling: ABSpelling

        var replacements: [Replacement] = []
        /// (scalar offset in the rewritten text, kind), in token order.
        var warnings: [(Int, ABWarning.Kind)] = []
        var untranslatedWords: [String] = []
        /// Bare Yiddish written for each name or keyword token, by its start offset.
        var writtenAt: [Int: String] = [:]

        init(dictionaries: ABDictionaries, positions: [TextPosition]) {
            self.dictionaries = dictionaries
            self.positions = positions
            self.scalarAt = AToBConverter.scalarIndexByUTF8(positions)
            self.converter = NameConverter(lexicon: dictionaries.lexicon)
            self.entries = ABEntryIndex(dictionaries)
            self.spelling = ABSpelling(spellings: dictionaries.spellings, keywords: dictionaries.keywords)
            self.words = ABWords(lexicon: dictionaries.lexicon, spelling: spelling)
        }

        func start(_ token: TokenSyntax) -> Int? { scalarAt[token.positionAfterSkippingLeadingTrivia.utf8Offset] }

        mutating func run(_ tree: SourceFileSyntax) {
            let tokens = Array(tree.tokens(viewMode: .sourceAccurate))
            var k = 0
            while k < tokens.count {
                let token = tokens[k]
                defer { k += 1 }
                guard let start = start(token) else { continue }
                let text = token.text
                let end = start + text.unicodeScalars.count

                // `#` directly before a word whose `#` spelling is a table key (`#selector`).
                if case .pound = token.tokenKind, token.trailingTriviaLength.utf8Length == 0, k + 1 < tokens.count,
                    tokens[k + 1].leadingTriviaLength.utf8Length == 0, Self.isWord(tokens[k + 1]),
                    let yiddish = dictionaries.keywords.yiddish(forEnglish: "#" + tokens[k + 1].text)
                {
                    replacements.append(Replacement(range: start..<(end + tokens[k + 1].text.unicodeScalars.count), text: yiddish))
                    k += 1
                    continue
                }
                if Self.isKeywordToken(token) {
                    keyword(text, range: start..<end)
                    continue
                }
                switch token.tokenKind {
                case .identifier, .dollarIdentifier: name(token, range: start..<end)
                default: continue
                }
            }
        }

        /// True if `token` is written directly after a `#` (no trivia between them).
        static func followsPound(_ token: TokenSyntax) -> Bool {
            guard token.leadingTriviaLength.utf8Length == 0,
                let previous = token.previousToken(viewMode: .sourceAccurate),
                case .pound = previous.tokenKind
            else { return false }
            return previous.trailingTriviaLength.utf8Length == 0
        }

        static func isWord(_ token: TokenSyntax) -> Bool {
            switch token.tokenKind {
            case .identifier, .keyword: return true
            default: return false
            }
        }

        /// A keyword token (§4.4): `TokenKind.keyword`, a `#` keyword token, an identifier `Type` or
        /// `Protocol` naming a member access, an identifier detail of a declaration modifier.
        static func isKeywordToken(_ token: TokenSyntax) -> Bool {
            switch token.tokenKind {
            case .keyword, .poundIf, .poundElse, .poundElseif, .poundEndif, .poundAvailable, .poundUnavailable,
                .poundSourceLocation:
                return true
            case .identifier:
                if token.text == "Type" || token.text == "Protocol",
                    token.parent?.keyPathInParent == \MemberAccessExprSyntax.declName
                {
                    return true
                }
                return token.keyPathInParent == \DeclModifierDetailSyntax.detail
            default:
                return false
            }
        }

        /// True if `token` is the platform of an availability argument: `PlatformVersionSyntax.platform`
        /// (`macOS 27` in `@available`, `#available`, `#unavailable`, `@backDeployed(before:)`), or an
        /// availability argument that is a bare token (`macOS` in `@available(macOS, introduced: 27)`,
        /// `iOSApplicationExtension` in `@available(iOSApplicationExtension, unavailable)`).
        static func isAvailabilityPlatform(_ token: TokenSyntax) -> Bool {
            token.keyPathInParent == \PlatformVersionSyntax.platform
                || token.keyPathInParent == \AvailabilityArgumentSyntax.argument
        }

        private mutating func keyword(_ text: String, range: Range<Int>) {
            if let yiddish = dictionaries.keywords.yiddish(forEnglish: text) {
                replacements.append(Replacement(range: range, text: yiddish))
                writtenAt[range.lowerBound] = yiddish
            } else if SwiftKeywords.all.contains(text) {
                // A table spelling with no row (small tables in fixtures): copied, reported.
                warnings.append((range.lowerBound, .untranslatedWord(word: text, name: text)))
            }
            // Keyword tokens outside the table's spellings (`@available` arguments, …) stay English
            // by design (docs/mode-b-lexer.md, "Which spellings are keywords").
        }

        private mutating func name(_ token: TokenSyntax, range: Range<Int>) {
            let decorated = DecoratedName(token.text)
            if decorated.isAnonymousClosureParameter || decorated.bare.isEmpty { return }
            let bare = decorated.bare
            let (role, _) = ModeBRoles.role(of: token)
            let at = range.lowerBound

            // 1. Kept names. A platform name in an availability argument (`@available`, `#available`,
            // `#unavailable`, `@backDeployed(before:)`, …) is one of Swift's closed set, not a name
            // of the program: written as it is, with no warning (D-0070 item 3, AB §4.5).
            if Self.isAvailabilityPlatform(token) { return }
            if role == .compilationCondition {
                warnings.append((at, .compilationCondition(name: bare)))
                return
            }

            // 2. Dictionary entries by name; 3. word by word.
            let conversion = converter.toYiddish(bare)
            let candidates = entries.candidates(
                for: bare, role: role, inSelector: ABSyntax.isInSelector(Syntax(token)), direction: .toYiddish)
            var yiddish: String
            if candidates.count == 1 {
                yiddish = candidates[0]
            } else if candidates.count > 1 {
                if conversion.issues.isEmpty, candidates.contains(where: { HebrewText.sameScalars($0, conversion.text) }) {
                    yiddish = conversion.text
                } else {
                    yiddish = bare
                }
                warnings.append((at, .dictionaryDisagreement(name: bare, candidates: candidates, wrote: yiddish)))
            } else {
                yiddish = conversion.text
                for issue in conversion.issues {
                    switch issue {
                    case .untranslated(let word):
                        warnings.append((at, .untranslatedWord(word: word, name: bare)))
                        let key = Self.lookupKey(word)
                        if !untranslatedWords.contains(key) { untranslatedWords.append(key) }
                    case .ambiguous(let word, let senses):
                        warnings.append((at, .ambiguousWord(word: word, name: bare, senses: senses.map(\.yiddish))))
                    case .unsupportedName:
                        warnings.append((at, .untranslatedWord(word: bare, name: bare)))
                    }
                }
            }

            // 4. Keyword collision (D-0051 item 1): the name as fmt writes it in official spelling must
            // not be a keyword's word, whether the Yiddish is that word or a variant of it.
            if !HebrewText.sameScalars(yiddish, bare), let keyword = spelling.keyword(readingName: yiddish),
                keyword.english != bare
            {
                warnings.append((at, .keywordCollision(name: bare, yiddish: keyword.yiddish, keyword: keyword.english)))
                yiddish = bare
            }
            // The same for a name written directly after `#` (a macro's name, D-0049): `#` and the
            // name in official spelling must not be a `#` keyword's text, which the Mode B lexer
            // would read as that keyword.
            if !HebrewText.sameScalars(yiddish, bare), Self.followsPound(token),
                let keyword = spelling.keyword(readingName: yiddish, afterPound: true), keyword.english != "#" + bare
            {
                warnings.append((at, .keywordCollision(name: bare, yiddish: keyword.yiddish, keyword: keyword.english)))
                yiddish = bare
            }
            // `writtenAt` keeps the lexicon's spelling (dictionary-3 entries are checked against the
            // lexicon); the text is written in official spelling, which fmt keeps (D-0051 item 2).
            writtenAt[at] = yiddish
            if !HebrewText.sameScalars(yiddish, bare) {
                replacements.append(Replacement(range: range, text: decorated.written(spelling.official(yiddish))))
            }
        }

        /// The lexicon lookup key of a word as it appears in a name (docs/lexicon-format.md §5.1
        /// step 3): a capitalized word in lower case; an acronym or a lower-case word as it is.
        static func lookupKey(_ word: String) -> String {
            let scalars = Array(word.unicodeScalars)
            guard let first = scalars.first, HebrewText.isASCIIUpper(first) else { return word }
            if scalars.count >= 2, scalars.allSatisfy(HebrewText.isASCIIUpper) { return word }
            return word.lowercased()
        }

        // MARK: Dictionary 3 (§5.2)

        func additions(tree: SourceFileSyntax, module: String) -> [DictionaryEntry] {
            var result: [DictionaryEntry] = []
            func bareEnglish(_ token: TokenSyntax) -> String { DecoratedName(token.text).bare }
            func bareYiddish(_ token: TokenSyntax) -> String {
                guard let start = start(token), let written = writtenAt[start] else { return bareEnglish(token) }
                return written
            }
            for declaration in ABSyntax.declarations(in: tree) {
                let englishBase: String
                let yiddishBase: String
                if let base = declaration.base {
                    // No entry for an operator, nor for a base A→B left exactly as written (D-0051
                    // item 6): neither can be written as an entry, and B→A gives it back as written.
                    guard case .identifier = base.tokenKind else { continue }
                    englishBase = bareEnglish(base)
                    yiddishBase = bareYiddish(base)
                    if HebrewText.sameScalars(yiddishBase, englishBase) { continue }
                } else if let keyword = declaration.keywordBase {
                    englishBase = keyword
                    // The design doc writes an initializer's Yiddish signature with an empty base.
                    if keyword == "init" {
                        yiddishBase = ""
                    } else if let word = dictionaries.keywords.yiddish(forEnglish: keyword) {
                        yiddishBase = word
                    } else {
                        continue
                    }
                } else {
                    continue
                }
                let englishLabels = declaration.labels?.map { $0.map(bareEnglish) ?? "_" }
                let yiddishLabels = declaration.labels?.map { $0.map(bareYiddish) ?? "_" }

                // Does the Yiddish give the English back word by word, as B→A reads it (after fmt)?
                func back(_ yiddish: String) -> NameConversion {
                    words.toEnglish(spelling.formatted(yiddish))
                }
                var exact = true
                if declaration.base != nil {
                    let back = back(yiddishBase)
                    exact = back.issues.isEmpty && HebrewText.sameScalars(back.text, englishBase)
                }
                for (english, yiddish) in zip(englishLabels ?? [], yiddishLabels ?? []) where english != "_" {
                    let back = back(yiddish)
                    if !back.issues.isEmpty || !HebrewText.sameScalars(back.text, english) { exact = false }
                }
                if exact { continue }

                let path = ([module] + ABSyntax.enclosingTypeNameTokens(of: declaration.node).map { level in
                    level.map(bareEnglish).joined(separator: ".")
                }).joined(separator: ".")
                guard SignatureGrammar.isValidNamespace(path) else { continue }
                let entry = DictionaryEntry(
                    dictionary: .project, namespace: Namespace(path),
                    english: Signature(baseName: englishBase, argumentLabels: englishLabels),
                    yiddish: Signature(baseName: yiddishBase, argumentLabels: yiddishLabels), location: nil)
                let known = dictionaries.project + result
                if known.contains(where: { $0.namespace == entry.namespace && HebrewText.sameScalars($0.english.text, entry.english.text) }) {
                    continue
                }
                result.append(entry)
            }
            return result
        }
    }
}
