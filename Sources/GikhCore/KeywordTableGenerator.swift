// Internal: KeywordTable.generate(from:) (docs/mode-b-lexer.md, "Rows").

enum KeywordTableGenerator {

    /// The spellings of SwiftKeywords.all that a `keyword: true` entry may name: all lower-case
    /// ASCII letters, no `#`.
    static let lowerCaseKeywords: Set<String> = Set(
        SwiftKeywords.all.filter { word in word.unicodeScalars.allSatisfy(HebrewText.isASCIILower) })

    static func generate(from lexicon: Lexicon) throws(KeywordTableError) -> KeywordTableBuild {
        // 1. Keyword entries.
        var keywordEntryByEnglish: [String: LexiconEntry] = [:]
        for entry in lexicon.entries where entry.keyword {
            guard let english = entry.english, lowerCaseKeywords.contains(english) else {
                throw .notASwiftKeyword(entry.reference)
            }
            if let first = keywordEntryByEnglish[english] {
                throw .conflictingKeywordEntries(first: first.reference, second: entry.reference)
            }
            keywordEntryByEnglish[english] = entry
        }

        var byEnglish: [String: [LexiconEntry]] = [:]
        for entry in lexicon.entries {
            guard let english = entry.english else { continue }
            byEnglish[english, default: []].append(entry)
        }

        // 2. One row or one noRow issue per spelling.
        var rows: [KeywordRow] = []
        var usedEntries: [[LexiconEntry]] = []
        var issueByKeyword: [String: KeywordIssue] = [:]
        for keyword in SwiftKeywords.all {
            let hasPound = keyword.unicodeScalars.first == "#"
            let english = hasPound ? String(keyword.unicodeScalars.dropFirst()) : keyword
            var used: [LexiconEntry] = []
            let conversion = NameConversionAlgorithm.toYiddish(english) { word in
                let all = byEnglish[word] ?? []
                let keywordOnes = all.filter(\.keyword)
                let candidates = keywordOnes.isEmpty ? all : keywordOnes
                if candidates.count == 1 { used.append(candidates[0]) }
                return candidates
            }
            guard conversion.issues.isEmpty else {
                issueByKeyword[keyword] = .noRow(keyword: keyword, reasons: conversion.issues)
                continue
            }
            let tier: Tier = used.contains { $0.tier == .suggested } ? .suggested : .canonical
            rows.append(KeywordRow(english: keyword, yiddish: (hasPound ? "#" : "") + conversion.text, tier: tier))
            usedEntries.append(used)
        }

        // 3. Duplicate Yiddish.
        let table = try KeywordTable(rows: rows)

        // 4. Words shared with other entries.
        for (row, used) in zip(rows, usedEntries) {
            let rowScalars = Array(row.yiddish.unicodeScalars)
            let shared = lexicon.entries.filter { entry in
                Array(entry.yiddish.unicodeScalars) == rowScalars && !used.contains(entry)
            }
            if !shared.isEmpty {
                issueByKeyword[row.english] = .sharedYiddish(
                    keyword: row.english, yiddish: row.yiddish, entries: shared.map(\.reference))
            }
        }

        let issues = SwiftKeywords.all.compactMap { issueByKeyword[$0] }
        return KeywordTableBuild(table: table, issues: issues)
    }
}
