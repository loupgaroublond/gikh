// Tasks 0186 and 0187 (D-0141, D-0142): what the spelling rules pin in the real lexicon.
//
//  1. No official spelling (the `yiddish` of a canonical or suggested entry) and no candidate
//     (its `yiddish` and `alternatives`) writes a digraph as two letters: וו, וי, יי. A letter that
//     carries a point is not half of a digraph (ייִ, ויִ, ווּ); ייַ is one (ײַ). Acronyms (a ״ inside
//     the word) are apart: each letter stands for itself.
//  2. None holds an unpointed פ (a final ף has no point).
//  3. None outside the canonical tier uses בּ דּ גּ תֿ כֿ: the keyboard types them, the YIVO
//     standard does not write them.
//  4. Every official spelling with a ligature records its two-letter spelling as a variant, so
//     `gikh fmt` rewrites it.

import Foundation
import Testing
import GikhCore

@Suite struct T0187_LexiconSpelling {

    /// `lexicon/` of the repository, located from this file.
    static let lexiconDirectory: URL = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../../lexicon")
        .standardizedFileURL

    static func lexicon() throws -> Lexicon { try Lexicon.load(directory: lexiconDirectory) }

    static let vav: UInt32 = 0x05D5
    static let yud: UInt32 = 0x05D9
    static let pasekh: UInt32 = 0x05B7
    static let dagesh: UInt32 = 0x05BC
    static let rafe: UInt32 = 0x05BF
    static let gershayim: UInt32 = 0x05F4

    static func isMark(_ s: UInt32) -> Bool {
        (0x0591...0x05C7).contains(s) && ![0x05BE, 0x05C0, 0x05C3, 0x05C6].contains(s)
    }

    /// The word as (letter, its marks) units.
    static func units(_ word: String) -> [(letter: UInt32, marks: [UInt32])] {
        var out: [(letter: UInt32, marks: [UInt32])] = []
        for s in word.unicodeScalars.map(\.value) {
            if isMark(s), !out.isEmpty {
                out[out.count - 1].marks.append(s)
            } else {
                out.append((s, []))
            }
        }
        return out
    }

    static func isAcronym(_ word: String) -> Bool {
        word.unicodeScalars.dropFirst().contains { $0.value == gershayim }
    }

    static func hasTwoLetterDigraph(_ word: String) -> Bool {
        let u = units(word)
        for (a, b) in zip(u, u.dropFirst()) where a.marks.isEmpty {
            if a.letter == vav, b.letter == vav || b.letter == yud, b.marks.isEmpty { return true }
            if a.letter == yud, b.letter == yud, b.marks.isEmpty || b.marks == [pasekh] { return true }
        }
        return false
    }

    static func hasUnpointedPe(_ word: String) -> Bool {
        units(word).contains { $0.letter == 0x05E4 && $0.marks.isEmpty }
    }

    static func hasLetterOutsideTheStandard(_ word: String) -> Bool {
        units(word).contains {
            ([0x05D1, 0x05D3, 0x05D2].contains($0.letter) && $0.marks.contains(dagesh))
                || ([0x05EA, 0x05DB].contains($0.letter) && $0.marks.contains(rafe))
        }
    }

    /// (where it is, the spelling): official spellings of both tiers, then the candidates.
    static func spellings() throws -> [(tier: String, word: String)] {
        let lexicon = try lexicon()
        var out = lexicon.entries.map { (tier: $0.tier.rawValue, word: $0.yiddish) }
        for candidate in lexicon.candidates {
            out.append(("candidates", candidate.yiddish))
            out += candidate.alternatives.map { ("candidates", $0) }
        }
        return out
    }

    @Test func theChecksThemselvesTellTheFormsApart() {
        // וואַרטן, אויב, צווייַג, שרייבן: digraphs in two letters.
        #expect(Self.hasTwoLetterDigraph("\u{05D5}\u{05D5}\u{05D0}\u{05B7}\u{05E8}\u{05D8}\u{05DF}"))
        #expect(Self.hasTwoLetterDigraph("\u{05D0}\u{05D5}\u{05D9}\u{05D1}"))
        #expect(Self.hasTwoLetterDigraph("\u{05E6}\u{05F0}\u{05D9}\u{05D9}\u{05B7}\u{05D2}"))
        #expect(Self.hasTwoLetterDigraph("\u{05E9}\u{05E8}\u{05D9}\u{05D9}\u{05D1}\u{05DF}"))
        // ייִדיש, רויִק, װוּ, פֿרױ: none.
        #expect(!Self.hasTwoLetterDigraph("\u{05D9}\u{05D9}\u{05B4}\u{05D3}\u{05D9}\u{05E9}"))
        #expect(!Self.hasTwoLetterDigraph("\u{05E8}\u{05D5}\u{05D9}\u{05B4}\u{05E7}"))
        #expect(!Self.hasTwoLetterDigraph("\u{05F0}\u{05D5}\u{05BC}"))
        #expect(!Self.hasTwoLetterDigraph("\u{05E4}\u{05BF}\u{05E8}\u{05F1}"))
        // סוף has a final ף; סופ and טיפ have a bare פ; טיפּ and אױף do not.
        #expect(Self.hasUnpointedPe("\u{05E1}\u{05D5}\u{05E4}"))
        #expect(Self.hasUnpointedPe("\u{05D8}\u{05D9}\u{05E4}"))
        #expect(!Self.hasUnpointedPe("\u{05D8}\u{05D9}\u{05E4}\u{05BC}"))
        #expect(!Self.hasUnpointedPe("\u{05D0}\u{05F1}\u{05E3}"))
        // בּ and תֿ are outside the standard; פּ, כּ and תּ are in it.
        #expect(Self.hasLetterOutsideTheStandard("\u{05D1}\u{05BC}"))
        #expect(Self.hasLetterOutsideTheStandard("\u{05EA}\u{05BF}"))
        #expect(!Self.hasLetterOutsideTheStandard("\u{05E4}\u{05BC}\u{05DB}\u{05BC}\u{05EA}\u{05BC}"))
    }

    @Test func noSpellingWritesADigraphAsTwoLetters() throws {
        let all = try Self.spellings()
        #expect(all.count > 2000)
        let found = all.filter { !Self.isAcronym($0.word) && Self.hasTwoLetterDigraph($0.word) }
        #expect(found.isEmpty, "\(found.map { "\($0.tier): \($0.word)" })")
    }

    @Test func noSpellingHasAnUnpointedPe() throws {
        let found = try Self.spellings().filter { Self.hasUnpointedPe($0.word) }
        #expect(found.isEmpty, "\(found.map { "\($0.tier): \($0.word)" })")
    }

    @Test func noSpellingOutsideCanonicalUsesALetterTheStandardDoesNotWrite() throws {
        let found = try Self.spellings().filter {
            $0.tier != Tier.canonical.rawValue && Self.hasLetterOutsideTheStandard($0.word)
        }
        #expect(found.isEmpty, "\(found.map { "\($0.tier): \($0.word)" })")
    }

    @Test func everyOfficialSpellingWithALigatureRecordsItsTwoLetterSpelling() throws {
        var missing: [String] = []
        var checked = 0
        for entry in try Self.lexicon().entries where !Self.isAcronym(entry.yiddish) {
            // By scalars: ײַ is one character, so a replacement by characters would not see its ײ.
            var scalars = String.UnicodeScalarView()
            for s in entry.yiddish.unicodeScalars {
                switch s.value {
                case 0x05F0: scalars.append(contentsOf: "\u{05D5}\u{05D5}".unicodeScalars)
                case 0x05F1: scalars.append(contentsOf: "\u{05D5}\u{05D9}".unicodeScalars)
                case 0x05F2: scalars.append(contentsOf: "\u{05D9}\u{05D9}".unicodeScalars)
                default: scalars.append(s)
                }
            }
            let two = String(scalars)
            guard !two.unicodeScalars.elementsEqual(entry.yiddish.unicodeScalars) else { continue }
            checked += 1
            if !entry.variants.contains(where: { $0.unicodeScalars.elementsEqual(two.unicodeScalars) }) {
                missing.append("\(entry.tier.rawValue): \(entry.yiddish)")
            }
        }
        #expect(checked > 200)
        #expect(missing.isEmpty, "\(missing)")
    }
}
