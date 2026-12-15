import Foundation
import GikhCore

/// `gikh lexicon --check <directory>`: loads the three tier files of `directory`, prints every
/// load error or tier conflict on its own line (`<file>:<line>: ...` where the location is
/// known), then every entry that uses a reserved keyword's word for another English word and every
/// non-final entry whose final typing is another entry's spelling (D-0144 items 8 and 1), and
/// returns 0 only if there is none of these.
func lexiconCommand(_ arguments: [String]) -> Int32 {
    switch arguments.first {
    case "--add": return lexiconAddCommand(Array(arguments.dropFirst()))
    case "--scan": return lexiconScanCommand(Array(arguments.dropFirst()))
    case "--suggest": return lexiconSuggestCommand(Array(arguments.dropFirst()))
    default: break
    }
    guard arguments.count == 2,
        ["--check", "--keyword-table", "--spelling-table", "--compiled-lexicon"].contains(arguments[0])
    else {
        fail(
            "lexicon takes --check, --keyword-table, --spelling-table or --compiled-lexicon <directory>, or --add, --scan, --suggest\n\(usage)",
            status: 64)
    }
    if arguments[0] == "--keyword-table" { return keywordTableCommand(absoluteURL(arguments[1])) }
    if arguments[0] == "--spelling-table" { return spellingTableCommand(absoluteURL(arguments[1])) }
    if arguments[0] == "--compiled-lexicon" { return compiledLexiconCommand(absoluteURL(arguments[1])) }
    let directory = absoluteURL(arguments[1])
    let lexicon: Lexicon
    do {
        lexicon = try Lexicon.load(directory: directory)
    } catch {
        print(describe(error))
        return 1
    }
    for conflict in lexicon.conflicts {
        print(describe(conflict))
    }
    if !lexicon.conflicts.isEmpty { return 1 }
    // D-0144 item 8: a reserved keyword's word stands for no other English word.
    let sharings = LexiconCheck.reservedWordSharings(in: lexicon)
    for sharing in sharings {
        print("\(sharing.other.location): error: \(sharing.message)")
    }
    // D-0144 item 1: a non-final entry whose final typing is another entry's spelling.
    let clashes = LexiconCheck.nonFinalClashes(in: lexicon)
    for clash in clashes {
        print("\(clash.entry.location): error: \(clash.message)")
    }
    if !sharings.isEmpty || !clashes.isEmpty { return 1 }
    print(
        "\(directory.path): \(lexicon.entries.count) entries, \(lexicon.candidates.count) candidates, no conflicts")
    return 0
}

/// `gikh lexicon --keyword-table <directory>`: generates the keyword table (dictionary 1) from
/// the lexicon in `directory` and prints the Swift source of the compiled table to standard
/// output (docs/mode-b-lexer.md, "The compiled table"). Every issue goes to standard error. Returns
/// non-zero, printing nothing to standard output, if the lexicon does not load, the table cannot be
/// built, or a word the table uses is missing from the lexicon.
func keywordTableCommand(_ directory: URL) -> Int32 {
    func report(_ line: String) {
        FileHandle.standardError.write(Data((line + "\n").utf8))
    }
    let lexicon: Lexicon
    do {
        lexicon = try Lexicon.load(directory: directory)
    } catch {
        report(describe(error))
        return 1
    }
    let build: KeywordTableBuild
    do {
        build = try KeywordTable.generate(from: lexicon)
    } catch {
        report(describe(error))
        return 1
    }
    for issue in build.issues {
        report(describe(issue))
    }
    let missing = LexiconCheck.missingWords(in: build.table.dictionaryEntries, lexicon: lexicon)
    for word in missing {
        report(
            "error: keyword table word \(word.word) is not in the lexicon (used by "
                + word.usedBy.map(\.english.text).joined(separator: ", ") + ")")
    }
    if !missing.isEmpty { return 1 }
    let canonical = build.table.rows.filter { $0.tier == .canonical }.count
    report(
        "keyword table: \(build.table.rows.count) rows (\(canonical) canonical, "
            + "\(build.table.rows.count - canonical) suggested) of \(SwiftKeywords.all.count) keywords, "
            + "\(build.issues.count) issues")
    FileHandle.standardOutput.write(Data(build.table.swiftSource().utf8))
    return 0
}

/// `gikh lexicon --spelling-table <directory>`: prints the Swift source of the compiled spelling
/// table generated from the lexicon in `directory` (docs/fmt-and-verify.md §9). Errors go to
/// standard error, as for `--keyword-table`; nothing is printed to standard output then.
func spellingTableCommand(_ directory: URL) -> Int32 {
    let lexicon: Lexicon
    do {
        lexicon = try Lexicon.load(directory: directory)
    } catch {
        FileHandle.standardError.write(Data((describe(error) + "\n").utf8))
        return 1
    }
    FileHandle.standardOutput.write(Data(SpellingTable.generate(from: lexicon).swiftSource().utf8))
    return 0
}

private func describe(_ issue: KeywordIssue) -> String {
    switch issue {
    case .noRow(let keyword, let reasons):
        let why = reasons.map { reason -> String in
            switch reason {
            case .untranslated(let word): return "no word for '\(word)'"
            case .ambiguous(let word, let candidates):
                return "'\(word)' is ambiguous: " + candidates.map(describe).joined(separator: "; ")
            case .unsupportedName: return "unsupported name"
            }
        }
        return "issue: no row for keyword \(keyword): " + why.joined(separator: ", ")
    case .sharedYiddish(let keyword, let yiddish, let entries):
        return "issue: keyword \(keyword) is \(yiddish), which is also the word of "
            + entries.map(describe).joined(separator: "; ")
    }
}

private func describe(_ row: KeywordRow) -> String {
    "\(row.english) = \(row.yiddish) [\(row.tier.rawValue)]"
}

private func describe(_ error: KeywordTableError) -> String {
    switch error {
    case .notASwiftKeyword(let entry):
        return "\(entry.location): error: keyword: true on an entry whose english is not a Swift keyword: "
            + describe(entry)
    case .conflictingKeywordEntries(let first, let second):
        return "\(second.location): error: a second keyword: true entry for the same English word: "
            + "\(describe(second)); earlier: \(describe(first))"
    case .duplicateYiddish(let first, let second):
        return "error: two keywords have the same Yiddish: \(describe(first)) and \(describe(second))"
    }
}

private func describe(_ reference: EntryReference) -> String {
    var text = "\(reference.location) [\(reference.tier.rawValue)] \(reference.yiddish)"
    if let english = reference.english { text += " = \(english)" }
    if let sense = reference.sense { text += " (sense: \(sense))" }
    return text
}

private func describe(_ conflict: TierConflict) -> String {
    let kind: String
    switch conflict.kind {
    case .sameSense: kind = "same sense, different Yiddish"
    case .duplicate: kind = "duplicate of a canonical entry"
    case .spellingClash: kind = "spelling clash (official spelling vs variant)"
    }
    return "\(conflict.suggested.location): conflict: \(kind); suggested entry dropped: "
        + "\(describe(conflict.suggested)); canonical entry: \(describe(conflict.canonical))"
}

func describe(_ error: GikhError) -> String {
    GikhErrorText.describe(error)
}

/// `gikh lexicon --compiled-lexicon <directory>`: prints the Swift source of
/// `Sources/GikhCore/Generated/CompiledLexiconText.swift` (docs/a-to-b.md §3.2): the canonical and
/// suggested tiers of `directory`, as they are. The lexicon must load (all three tiers, as for
/// `--check`); errors go to standard error and nothing is printed to standard output then.
func compiledLexiconCommand(_ directory: URL) -> Int32 {
    do {
        _ = try Lexicon.load(directory: directory)
    } catch {
        FileHandle.standardError.write(Data((describe(error) + "\n").utf8))
        return 1
    }
    func read(_ name: String) -> String? {
        FileManager.default.contents(atPath: directory.appendingPathComponent(name).path)
            .flatMap { String(validating: $0, as: UTF8.self) }
    }
    guard let canonical = read("canonical.yaml"), let suggested = read("suggested.yaml") else {
        FileHandle.standardError.write(Data("\(directory.path): error: cannot read the tier files as UTF-8\n".utf8))
        return 1
    }
    FileHandle.standardOutput.write(Data(CompiledLexicon.swiftSource(canonical: canonical, suggested: suggested).utf8))
    return 0
}
