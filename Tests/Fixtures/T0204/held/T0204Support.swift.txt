// Tasks 0204 and 0205: what the suites T0204_* (held, red) and T0205_* (green) share, on top of
// T0193Support (`T0193Program`, `T0193.convert`, `T0193.outcomes`, …), which they reuse.
//
// As there: every program is English text inside the test source, converted at test time by the
// `gikh` of this build. No Yiddish is written in these suites; where a test needs the Yiddish of
// a name it reads it from Mode C or from the facts file.

import Foundation
import Testing

enum T0204 {
    /// A line of text without the marks Mode B adds for direction (isolates, embeddings, marks).
    static func plain(_ line: String) -> String {
        String(
            String.UnicodeScalarView(
                line.unicodeScalars.filter {
                    !(0x2066...0x2069).contains($0.value) && !(0x202A...0x202E).contains($0.value)
                        && $0.value != 0x200E && $0.value != 0x200F
                }))
    }

    /// The lines of a text file.
    static func lines(_ url: URL) throws -> [String] {
        String(decoding: try Data(contentsOf: url), as: UTF8.self)
            .split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
    }

    /// How often the English word `label` stands on `line` as an argument label: `(label:`,
    /// `label: value`, and in a declaration before the parameter's own name (`label name:`).
    static func count(_ label: String, in line: String) throws -> Int {
        let pattern = try Regex("\(label)(\\s+[\\p{L}_][\\p{L}\\p{N}_]*)?\\s*:")
        return line.matches(of: pattern).filter { match in
            // Not the end of a longer name, and not a member (`x.label: …` in a dictionary).
            guard match.range.lowerBound > line.startIndex else { return true }
            let before = line[line.index(before: match.range.lowerBound)]
            return !(before.isLetter || before.isNumber || "_$.".contains(before))
        }.count
    }

    /// How often the English word `word` stands on `line` as a whole name, anywhere.
    static func occurrences(_ word: String, in line: String) -> Int {
        func isNamePart(_ character: Character) -> Bool { character.isLetter || character.isNumber || "_$".contains(character) }
        var count = 0
        var rest = line[...]
        while let found = rest.range(of: word) {
            let before = found.lowerBound > line.startIndex ? line[line.index(before: found.lowerBound)] : " "
            let after = found.upperBound < line.endIndex ? line[found.upperBound] : " "
            if !isNamePart(before) && !isNamePart(after) { count += 1 }
            rest = rest[found.upperBound...]
        }
        return count
    }

    struct Texts {
        /// File → the Mode B lines, without direction marks.
        var modeB: [String: [String]]
        var converted: T0193.Converted
        /// True if B→A gave every English file back byte for byte.
        var englishIsBack: Bool
    }

    /// A→B, B→C with the report (B→C→B exact is expected inside), and B→A compared with the
    /// English files byte for byte.
    static func texts(
        _ program: T0193Program, _ extra: [String] = [], sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws -> Texts? {
        let work = try W08R.temporaryDirectory("t0204")
        defer { try? FileManager.default.removeItem(at: work) }
        guard let converted = try T0193.convert(program, extra, in: work, sourceLocation: sourceLocation) else { return nil }
        let names = program.files.keys.sorted()
        let toA = try W08R.run(
            try W08R.gikhExecutable(), ["to-english"] + names.map { "b/\($0).gikh" } + ["-o", "english"], in: work)
        #expect(toA.status == 0, "\(program.name): B→A: \(toA)", sourceLocation: sourceLocation)
        var modeB: [String: [String]] = [:]
        var same = toA.status == 0
        for file in names {
            modeB[file] = try lines(work.appending(path: "b/\(file).gikh")).map(plain)
            let back = try? Data(contentsOf: work.appending(path: "english/\(file).swift"))
            if back != Data((program.files[file] ?? "").utf8) { same = false }
        }
        return Texts(modeB: modeB, converted: converted, englishIsBack: same)
    }

    /// B→A gives the English program back byte for byte (and B→C→B gives Mode B back).
    static func expectRoundTrips(
        _ program: T0193Program, _ extra: [String] = [], sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws {
        let texts = try #require(try texts(program, extra, sourceLocation: sourceLocation), sourceLocation: sourceLocation)
        #expect(texts.englishIsBack, "\(program.name): B→A is not the English program", sourceLocation: sourceLocation)
    }

    /// English that B→C wrote is reported, and nothing else is: on every line, for every word of
    /// `labels`, the report has a row with that English word for each place where Mode C has the
    /// English label and Mode B has not, and no more rows than Mode C has that word on the line.
    ///
    /// This holds whichever step repairs the defect. If English→Yiddish leaves the label of a
    /// member without a wrapper in English, Mode B has it too and no row is owed (as for the
    /// member's own name today). If B→C restores it, each restored label has its row.
    static func expectEnglishLabelsAreReported(
        _ program: T0193Program, labels: [String], _ extra: [String] = [],
        sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws {
        let texts = try #require(try texts(program, extra, sourceLocation: sourceLocation), sourceLocation: sourceLocation)
        for (file, code) in texts.converted.code {
            let modeB = texts.modeB[file] ?? []
            for (index, line) in code.enumerated() {
                for label in labels {
                    let inC = try count(label, in: line)
                    let inB = index < modeB.count ? try count(label, in: modeB[index]) : 0
                    let rows = texts.converted.rows.filter {
                        $0.file == file && $0.line == String(index + 1) && $0.english == label
                    }
                    #expect(
                        rows.count >= inC - inB && rows.count <= occurrences(label, in: line),
                        "\(program.name)/\(file) line \(index + 1): `\(label):` \(inC) in Mode C, \(inB) in Mode B, rows \(rows)",
                        sourceLocation: sourceLocation)
                    #expect(rows.allSatisfy { !$0.fallbackClass.isEmpty && !$0.yiddish.isEmpty }, "\(rows)", sourceLocation: sourceLocation)
                }
            }
        }
    }

    /// Everything both ways of repairing must give: the English program and Mode C print the
    /// same, B→C→B and B→A are byte-exact, and English that B→C wrote for `labels` is reported.
    static func expectAll(
        _ program: T0193Program, labels: [String], _ extra: [String] = [],
        sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws {
        try T0193.expectSameMeaning(program, extra, sourceLocation: sourceLocation)
        let texts = try #require(try texts(program, extra, sourceLocation: sourceLocation), sourceLocation: sourceLocation)
        #expect(texts.englishIsBack, "\(program.name): B→A is not the English program", sourceLocation: sourceLocation)
        try expectEnglishLabelsAreReported(program, labels: labels, extra, sourceLocation: sourceLocation)
    }

    /// The labels of the first compound name or call `open…)` in `lines`: `a.f(x:y:)` and
    /// `a.f(x: 1, y: 2)` both give `["x", "y"]` (the text before each colon at depth 0, trimmed;
    /// arguments must not hold a colon of their own outside brackets).
    static func labels(after open: String, in lines: [String]) -> [String]? {
        for line in lines {
            guard let start = line.range(of: open) else { continue }
            var depth = 0
            var current = ""
            var found: [String] = []
            for character in line[start.upperBound...] {
                if "([{".contains(character) {
                    depth += 1
                } else if ")]}".contains(character) {
                    if depth == 0 { return found }
                    depth -= 1
                } else if depth == 0 {
                    if character == ":" {
                        found.append(current.trimmingCharacters(in: .whitespaces))
                        current = ""
                    } else if character == "," {
                        current = ""
                    } else {
                        current.append(character)
                    }
                }
            }
        }
        return nil
    }

    /// True if `text` has a Latin letter.
    static func hasLatin(_ text: String) -> Bool {
        text.unicodeScalars.contains { ("a"..."z").contains($0) || ("A"..."Z").contains($0) }
    }

    // MARK: the two steps of the build plugin

    /// The facts file of a program, as `gikh target-facts` writes it for the program's Mode B.
    /// It stays on disk until `remove()`.
    struct Facts {
        var text: String
        /// The file, for `to-hybrid --target-facts`.
        var path: String
        var directory: URL
        /// `--target-facts <path>`.
        var option: [String] { ["--target-facts", path] }
        func remove() { try? FileManager.default.removeItem(at: directory) }
    }

    /// A→B in a directory of its own, then `gikh target-facts` on the `.gikh` files (in the
    /// opposite order when `reversed`). The facts hold no path, so they serve the same program
    /// converted elsewhere (`T0193.outcomes(program, facts.option)` is the build plugin's two
    /// steps). Nil with an issue when a step says no.
    static func facts(
        _ program: T0193Program, reversed: Bool = false, sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws -> Facts? {
        let work = try W08R.temporaryDirectory("t0204-facts")
        _ = try T0193.write(program, in: work)
        let gikh = try W08R.gikhExecutable()
        let names = program.files.keys.sorted()
        let inputs = (reversed ? names.reversed() : names).map { "b/\($0).gikh" }
        for arguments in [["to-yiddish", "a", "-o", "b"], ["target-facts"] + inputs + ["-o", "facts.txt"]] {
            let result = try W08R.run(gikh, arguments, in: work)
            guard result.status == 0 else {
                Issue.record("\(program.name): \(arguments[0]): \(result)", sourceLocation: sourceLocation)
                try? FileManager.default.removeItem(at: work)
                return nil
            }
        }
        let url = work.appending(path: "facts.txt")
        return Facts(text: String(decoding: try Data(contentsOf: url), as: UTF8.self), path: url.path, directory: work)
    }

    /// The values of the facts file's lines of `kind`, in the file's order.
    static func values(_ kind: String, in facts: String) -> [String] {
        facts.split(separator: "\n").compactMap { line in
            let fields = line.split(separator: "\t", omittingEmptySubsequences: false)
            return fields.count == 2 && fields[0] == kind ? String(fields[1]) : nil
        }
    }

    /// True if `values` are strictly ascending by Unicode scalar values (sorted, each once).
    static func ascending(_ values: [String]) -> Bool {
        zip(values, values.dropFirst()).allSatisfy { Array($0.unicodeScalars).lexicographicallyPrecedes(Array($1.unicodeScalars)) { $0.value < $1.value } }
    }
}
