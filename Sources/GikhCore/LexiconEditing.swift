// Internal: minimal YAML appends, `gikh lexicon --add`, dictionary 4 and `--suggest`
// (docs/tooling.md §5, cited as TL §N). The public API is in LexiconTools.swift.

import SwiftParser
import SwiftSyntax
import Yams

enum LexiconEditing {

    // MARK: TL §5.1

    static func append(items: [String], toList key: String, in text: String) throws(YAMLAppend.Problem) -> String {
        var lines = ToolingText.split(text, on: "\n")
        let isTopLevel: (String) -> Bool = { line in
            guard let first = line.unicodeScalars.first else { return false }
            return first != " " && first != "#" && first != "\t"
        }
        guard let index = lines.lastIndex(where: isTopLevel),
            lines[index] == key + ":" || lines[index] == key + ": []"
        else { throw .listNotLast(key: key) }
        let wasFlowEmpty = lines[index] == key + ": []"
        let hasItems =
            !wasFlowEmpty
            && lines[(index + 1)...].contains { line in
                let trimmed = line.drop { $0 == " " || $0 == "\t" }
                return !trimmed.isEmpty && !trimmed.hasPrefix("#")
            }
        if wasFlowEmpty { lines[index] = key + ":" }
        var result = lines.joined(separator: "\n")
        if !result.hasSuffix("\n") { result += "\n" }
        for (offset, item) in items.enumerated() {
            if offset > 0 || hasItems { result += "\n" }
            result += item
        }
        return result
    }

    // MARK: TL §5.2

    static func parseAddition(english: String, yiddish: String, note: String?) throws(LexiconAddRejection)
        -> ProjectNameAddition
    {
        let scalars = Array(english.unicodeScalars)
        var depth = 0
        var lastDot: Int?
        for (i, s) in scalars.enumerated() {
            switch s {
            case "(": depth += 1
            case ")": depth -= 1
            case "." where depth == 0: lastDot = i
            default: break
            }
        }
        guard let dot = lastDot else {
            throw .invalid(message: "\(english) is not qualified: write <namespace>.<signature>")
        }
        let namespace = HebrewText.string(scalars[..<dot])
        let signatureText = HebrewText.string(scalars[(dot + 1)...])
        guard SignatureGrammar.isValidNamespace(namespace) else {
            throw .invalid(message: "invalid namespace '\(namespace)'")
        }
        guard let englishSignature = SignatureGrammar.parse(signatureText) else {
            throw .invalid(message: "invalid signature '\(signatureText)'")
        }
        let normalized = Orthography.normalize(yiddish)
        guard let yiddishSignature = SignatureGrammar.parse(normalized) else {
            throw .invalid(message: "invalid signature '\(normalized)'")
        }
        let sameShape: Bool
        switch (englishSignature.argumentLabels, yiddishSignature.argumentLabels) {
        case (nil, nil): sameShape = true
        case let (e?, y?): sameShape = e.count == y.count
        default: sameShape = false
        }
        guard sameShape else {
            throw .invalid(message: "the signatures differ in shape: \(englishSignature.text) / \(yiddishSignature.text)")
        }
        return ProjectNameAddition(
            namespace: Namespace(namespace), english: englishSignature, yiddish: yiddishSignature, note: note)
    }

    static func source(of entry: DictionaryEntry) -> String {
        switch entry.dictionary {
        case .keywords: return "the keyword table (dictionary 1)"
        case .bibliotek: return "ביבליאטעק (dictionary 2)"
        case .macrosAndSelectors: return "macros and selectors (dictionary 5)"
        case .project: return entry.location.map(\.description) ?? "the project dictionary (dictionary 3)"
        }
    }

    static func collisionMessage(_ error: GikhError) -> String {
        switch error {
        case .duplicateYiddishName(let namespace, let first, let second):
            return "collision in \(namespace.path): \(second.english.text) = \(second.yiddish.text) has the Yiddish "
                + "signature of \(first.english.text) = \(first.yiddish.text) in \(source(of: first))"
        case .duplicateEnglishName(let namespace, let first, let second):
            return "collision in \(namespace.path): \(second.english.text) is already mapped to "
                + "\(first.yiddish.text) in \(source(of: first))"
        default:
            return GikhErrorText.describe(error)
        }
    }

    static func message(_ rejection: LexiconAddRejection) -> String {
        switch rejection {
        case .invalid(let message): return message
        case .missingWords(let yiddish, let words):
            return "\(yiddish.text) uses words in neither canonical nor suggested: " + words.joined(separator: ", ")
        case .collision(let error): return collisionMessage(error)
        case .existingCollision(let error):
            return "the dictionaries already collide before this addition: \(collisionMessage(error)); run gikh verify"
        case .cannotAppend(let file, let key):
            return "\(file) cannot be appended to: \(key) is not its last top-level key"
        case .projectFileInvalid(let error): return GikhErrorText.describe(error)
        }
    }

    static func add(
        _ addition: ProjectNameAddition, existing: SourceText?, fileLabel: String, lexicon: Lexicon,
        otherDictionaries: [DictionaryEntry]
    ) throws(LexiconAddRejection) -> String {
        var existingEntries: [DictionaryEntry] = []
        let newText: String
        if let existing {
            do {
                existingEntries = try ProjectDictionaryLoader.entries(SourceText(text: existing.text, file: fileLabel))
            } catch {
                throw .projectFileInvalid(error)
            }
            do {
                newText = try YAMLAppend.appending(items: [addition.itemText], toList: "names", in: existing.text)
            } catch {
                throw .cannotAppend(file: fileLabel, key: "names")
            }
        } else {
            newText = "format: 1\nnames:\n" + addition.itemText
        }
        let newEntries: [DictionaryEntry]
        do {
            newEntries = try ProjectDictionaryLoader.entries(SourceText(text: newText, file: fileLabel))
        } catch {
            throw .projectFileInvalid(error)
        }
        let added = DictionaryEntry(
            dictionary: .project, namespace: addition.namespace, english: addition.english, yiddish: addition.yiddish,
            location: newEntries.last?.location)
        let missing = LexiconCheck.missingWords(in: [added], lexicon: lexicon).map(\.word)
        if !missing.isEmpty { throw .missingWords(yiddish: addition.yiddish, words: missing) }
        do {
            _ = try NameMap(entries: otherDictionaries + existingEntries)
        } catch {
            throw .existingCollision(error)
        }
        do {
            _ = try NameMap(entries: otherDictionaries + newEntries)
        } catch {
            throw .collision(error)
        }
        guard newEntries.count == existingEntries.count + 1, let last = newEntries.last,
            BibliotekRules.sameScalars(last.namespace.path, addition.namespace.path),
            BibliotekRules.sameScalars(last.english.text, addition.english.text),
            BibliotekRules.sameScalars(last.yiddish.text, addition.yiddish.text)
        else { throw .cannotAppend(file: fileLabel, key: "names") }
        return newText
    }

    // MARK: TL §5.2.2 check 3a: project macro names (D-0090 item 3)

    static func namesProjectMacro(
        _ addition: ProjectNameAddition, modeA: [String], modeB: [String], spellings: SpellingTable,
        keywords: KeywordTable
    ) -> Bool {
        guard !addition.namespace.path.unicodeScalars.contains(".") else { return false }
        let english = addition.english.baseName
        for text in modeA where fileScopeMacros(inModeA: text).contains(where: { HebrewText.sameScalars($0, english) }) {
            return true
        }
        let spelling = ABSpelling(spellings: spellings, keywords: keywords)
        let yiddish = spelling.official(addition.yiddish.baseName)
        for text in modeB {
            for name in fileScopeMacros(inModeB: text, keywords: keywords)
            where HebrewText.sameScalars(name, english) || HebrewText.sameScalars(spelling.official(name), yiddish) {
                return true
            }
        }
        return false
    }

    /// The names of the macros a Swift text declares at file scope, also inside `#if` there.
    static func fileScopeMacros(inModeA text: String) -> [String] {
        var names: [String] = []
        func collect(_ items: CodeBlockItemListSyntax) {
            for item in items {
                if let macro = item.item.as(MacroDeclSyntax.self) {
                    names.append(unbackticked(macro.name.text))
                } else if let conditional = item.item.as(IfConfigDeclSyntax.self) {
                    for clause in conditional.clauses {
                        if case .statements(let statements)? = clause.elements { collect(statements) }
                    }
                }
            }
        }
        collect(Parser.parse(source: text).statements)
        return names
    }

    /// The words that follow the keyword `macro` outside every bracket of a Mode B text; none
    /// if the text does not lex.
    static func fileScopeMacros(inModeB text: String, keywords: KeywordTable) -> [String] {
        guard let lexed = try? ModeBLexer(keywords: keywords).lex(text) else { return [] }
        var names: [String] = []
        var depth = 0
        var afterMacro = false
        for token in lexed.tokens {
            switch token.kind {
            case .whitespace, .newline, .marker, .lineComment, .blockComment: continue
            case .punctuation:
                if token.text == "(" || token.text == "[" || token.text == "{" { depth += 1 }
                if token.text == ")" || token.text == "]" || token.text == "}" { depth -= 1 }
                afterMacro = false
            case .interpolationOpen:
                depth += 1
                afterMacro = false
            case .interpolationClose:
                depth -= 1
                afterMacro = false
            case .word:
                if afterMacro {
                    names.append(unbackticked(token.text))
                    afterMacro = false
                } else {
                    afterMacro = depth == 0 && token.keywordSpelling == "macro" && !token.text.hasPrefix("`")
                }
            default: afterMacro = false
            }
        }
        return names
    }

    private static func unbackticked(_ text: String) -> String {
        text.hasPrefix("`") && text.hasSuffix("`") && text.count >= 2 ? String(text.dropFirst().dropLast()) : text
    }

    // MARK: TL §5.4.1

    static func loadCommonWords(_ source: SourceText) throws(GikhError) -> CommonWords {
        let yaml = try YAMLFile(source)
        let items = try YAMLTopLevel.read(yaml, knownKeys: ["format", "words"], tier: nil, listKey: "words")
        var proposals: [String: [CommonWordProposal]] = [:]
        var firstReference: [String: EntryReference] = [:]
        for item in items {
            try item.checkKeys(["english", "proposals"])
            guard let english = try item.string("english") else { throw .missingKey(item.location, key: "english") }
            if LexiconRules.casing(ofEnglish: english) == nil {
                throw .invalidValue(item.location, key: "english", problem: .invalidEnglishWord)
            }
            guard let node = item.value("proposals") else { throw .missingKey(item.location, key: "proposals") }
            guard case .sequence(let sequence) = node else {
                throw .wrongType(item.location, key: "proposals", expected: .list)
            }
            if sequence.isEmpty { throw .invalidValue(item.location, key: "proposals", problem: .empty) }
            var list: [CommonWordProposal] = []
            for proposalNode in sequence {
                let location = yaml.location(yaml.itemLine(of: proposalNode))
                guard case .mapping(let mapping) = proposalNode else { throw .notAMapping(location) }
                let proposal = YAMLEntry(mapping: mapping, location: location)
                try proposal.checkKeys(["yiddish", "note", "origin", "register", "etymology"])
                for key in ["yiddish", "note", "origin", "register", "etymology"] where !proposal.has(key) {
                    throw .missingKey(location, key: key)
                }
                let yiddish = try proposal.string("yiddish") ?? ""
                if let problem = LexiconRules.yiddishWordProblem(yiddish, isVariant: false) {
                    throw .invalidValue(location, key: "yiddish", problem: problem)
                }
                let note = try proposal.string("note") ?? ""
                if HebrewText.isBlank(note) { throw .invalidValue(location, key: "note", problem: .empty) }
                let originText = try proposal.string("origin") ?? ""
                guard let origin = Origin(rawValue: originText) else {
                    throw .invalidValue(location, key: "origin", problem: .unknownOrigin(originText))
                }
                let register = try proposal.string("register") ?? ""
                if HebrewText.isBlank(register) { throw .invalidValue(location, key: "register", problem: .empty) }
                let etymology = try proposal.string("etymology") ?? ""
                if HebrewText.isBlank(etymology) { throw .invalidValue(location, key: "etymology", problem: .empty) }
                list.append(
                    CommonWordProposal(yiddish: yiddish, note: note, origin: origin, register: register, etymology: etymology))
            }
            let reference = EntryReference(
                tier: .candidates, location: item.location, yiddish: list[0].yiddish, english: english, sense: nil)
            if let first = firstReference[english] { throw .duplicateSense(first: first, second: reference) }
            firstReference[english] = reference
            proposals[english] = list
        }
        return CommonWords(proposals: proposals)
    }

    // MARK: TL §5.4.2

    static let suggestedNoteSuffix =
        " Proposed by `gikh lexicon --suggest` from the common-words list, for the user to review."

    static func plan(
        words: [String], canonical: SourceText, suggested: SourceText, candidates: SourceText, commonWords: CommonWords
    ) throws(GikhError) -> SuggestionPlan {
        let lexicon = try Lexicon.load(canonical: canonical, suggested: suggested, candidates: candidates)
        let known = Set(lexicon.entries.compactMap(\.english))
        var candidatePairs = Set(lexicon.candidates.map { [$0.english ?? "", $0.yiddish] })
        var unique: [String] = []
        for word in words where !unique.contains(word) { unique.append(word) }
        unique.sort(by: BibliotekRules.scalarLess)

        var outcomes: [SuggestionOutcome] = []
        var suggestedItems: [String] = []
        var candidateItems: [String] = []
        for word in unique {
            if known.contains(word) {
                outcomes.append(.known(english: word))
                continue
            }
            guard let proposals = commonWords.proposals[word], let first = proposals.first else {
                outcomes.append(.noProposal(english: word))
                continue
            }
            suggestedItems.append(
                "  - yiddish: \(first.yiddish)\n    english: \(word)\n    note: "
                    + YAMLAppend.quoted(first.note + suggestedNoteSuffix) + "\n")
            var count = 0
            for (index, proposal) in proposals.enumerated() {
                guard candidatePairs.insert([word, proposal.yiddish]).inserted else { continue }
                var item = "  - yiddish: \(proposal.yiddish)\n    english: \(word)\n"
                item += "    note: \(YAMLAppend.quoted(proposal.note))\n"
                item += "    origin: \(proposal.origin.rawValue)\n"
                item += "    register: \(YAMLAppend.quoted(proposal.register))\n"
                item += "    etymology: \(YAMLAppend.quoted(proposal.etymology))\n"
                let others = proposals.enumerated().filter { $0.offset != index }.map(\.element.yiddish)
                if !others.isEmpty { item += "    alternatives: [" + others.joined(separator: ", ") + "]\n" }
                candidateItems.append(item)
                count += 1
            }
            outcomes.append(.suggested(english: word, yiddish: first.yiddish, candidates: count))
        }

        func appended(_ items: [String], to source: SourceText) throws(GikhError) -> String? {
            guard !items.isEmpty else { return nil }
            do {
                return try YAMLAppend.appending(items: items, toList: "entries", in: source.text)
            } catch {
                throw .wrongType(SourceLocation(file: source.file, line: 1), key: "entries", expected: .list)
            }
        }
        let suggestedText = try appended(suggestedItems, to: suggested)
        let candidatesText = try appended(candidateItems, to: candidates)
        if suggestedText != nil || candidatesText != nil {
            let after = try Lexicon.load(
                canonical: canonical, suggested: SourceText(text: suggestedText ?? suggested.text, file: suggested.file),
                candidates: SourceText(text: candidatesText ?? candidates.text, file: candidates.file))
            if after.conflicts.count > lexicon.conflicts.count {
                let conflict = after.conflicts.first { !lexicon.conflicts.contains($0) } ?? after.conflicts[0]
                throw .duplicateSense(first: conflict.canonical, second: conflict.suggested)
            }
        }
        return SuggestionPlan(outcomes: outcomes, suggestedText: suggestedText, candidatesText: candidatesText)
    }
}
