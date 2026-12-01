// Task 0138, the library itself: the three symbols are in the compiled dictionary 2 (`CompiledBibliotek.manifest`,
// generated from bibliotek/manifest.yaml). Red at the head; green after the selection and configuration change
// and `gikh bridge --generate` (evidence/W07/gen2-tests-report.md §2). The Yiddish words are not pinned here:
// they are the translator's.

import Testing
import GikhCore

@Suite struct T0138_3_Library {

    static func entries(_ namespace: String, _ english: String) -> [ManifestEntry] {
        CompiledBibliotek.manifest.entries.filter { $0.namespace.path == namespace && $0.english.text == english }
    }

    @Test func sinIsWrappedInTheFoundationGroup() {
        let found = Self.entries("Foundation", "sin(_:)")
        #expect(found.count == 1 && found.first?.kind == .function, "\(found.count) entries for Foundation sin(_:)")
        // The CoreGraphics overload (CGFloat) keeps its own entry; both carry one Yiddish name, as in English.
        let graphics = Self.entries("CoreGraphics", "sin(_:)")
        #expect(graphics.count == 1)
        if let a = found.first, let b = graphics.first {
            expectScalars(a.yiddish.text, b.yiddish.text, "Foundation and CoreGraphics sin(_:)")
        }
    }

    @Test func theOverlayModuleBelongsToTheFoundationGroup() {
        #expect(
            CompiledBibliotek.manifest.inputs.contains {
                $0 == "usr/lib/swift/_DarwinFoundation1.swiftmodule/arm64e-apple-macos.swiftinterface"
            }, "inputs: no _DarwinFoundation1 interface")
    }

    @Test func nsRangeInitInIsWrapped() {
        let found = Self.entries("Foundation.NSRange", "init(_:in:)")
        #expect(found.count == 1 && found.first?.kind == .initializer, "\(found.count) entries for Foundation.NSRange init(_:in:)")
        #expect(found.first?.yiddish.argumentLabels?.first == "_")
        #expect(found.first?.yiddish.argumentLabels?.last != "in")
    }

    @Test func appInitNeedsNoRename() {
        let found = CompiledBibliotek.manifest.unwrapped.filter {
            $0.namespace.path == "SwiftUI.App" && $0.english.text == "init()"
        }
        #expect(found.count == 1 && found.first?.reason == .noRenameNeeded, "\(found)")
    }
}
