// Task 0139, the library itself (`CompiledBibliotek.manifest`): the two initializers the cli app's attributes
// use are wrapped with `wrappedValue` in English. Red at the head; green after the reader change, the two
// selection items and `gikh bridge --generate` (evidence/W07/gen2-tests-report.md §3). The other Yiddish labels
// are the translator's and are not pinned.

import Testing
import GikhCore

@Suite struct T0139_3_Library {

    static let needed: [(String, String)] = [
        ("ArgumentParser.Option", "init(wrappedValue:name:parsing:help:completion:)"),
        ("ArgumentParser.Flag", "init(wrappedValue:name:help:)"),
    ]

    @Test func theTwoInitializersAreWrappedWithTheLabelEnglish() {
        for (namespace, english) in Self.needed {
            let found = CompiledBibliotek.manifest.entries.filter {
                $0.namespace.path == namespace && $0.english.text == english
            }
            #expect(found.count == 1, "\(found.count) entries for \(namespace) \(english)")
            guard let entry = found.first, let labels = entry.yiddish.argumentLabels else { continue }
            #expect(labels.first == "wrappedValue", "\(namespace) \(english): first label \(fp(labels.first ?? ""))")
            #expect(!labels.dropFirst().contains { $0.unicodeScalars.allSatisfy(\.isASCII) }, "\(labels.map { fp($0) })")
        }
    }

    @Test func noEntryOfAPropertyWrapperTranslatesTheLabel() {
        // Every ArgumentParser initializer whose English starts with `wrappedValue` keeps it.
        for entry in CompiledBibliotek.manifest.entries
        where entry.namespace.path.hasPrefix("ArgumentParser.") && entry.english.argumentLabels?.first == "wrappedValue" {
            #expect(entry.yiddish.argumentLabels?.first == "wrappedValue", "\(entry.namespace.path) \(entry.english.text)")
        }
    }

    @Test func theNameSpecificationMembersTheAttributesUseAreWrapped() {
        // `name: .shortAndLong` and `name: .customLong("…")` resolve to the static members of NameSpecification
        // itself (measured), not of NameSpecification.Element; both are wrapped at the head and must stay.
        for english in ["shortAndLong", "customLong(_:withSingleDash:)"] {
            #expect(
                CompiledBibliotek.manifest.entries.contains {
                    $0.namespace.path == "ArgumentParser.NameSpecification" && $0.english.text == english
                }, "ArgumentParser.NameSpecification \(english)")
        }
    }
}
