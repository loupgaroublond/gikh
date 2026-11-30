// Shared helpers for the tests of task 0106 (W07 review points F5–F10, H2): runs of the generator on the small
// fixtures under Tests/Fixtures/W07/t0106/. Rules as in W07Support.swift and W07ReviewSupport.swift (scalars and
// bytes, `\u{...}` with braces only, no swift-syntax, no subprocess, fixtures only).

import Foundation
import Testing
import GikhCore

enum W07T0106 {
    static func lexicon() throws -> Lexicon {
        try Lexicon.load(
            canonical: SourceText(text: try W07.text("t0106/lexicon/canonical.yaml"), file: "canonical.yaml"),
            suggested: SourceText(text: try W07.text("t0106/lexicon/suggested.yaml"), file: "suggested.yaml"),
            candidates: SourceText(text: try W07.text("t0106/lexicon/candidates.yaml"), file: "candidates.yaml"))
    }

    /// The generator on one fixture directory under t0106/, its interfaces as the configuration names them.
    static func generate(_ directory: String) throws -> BibliotekGeneration {
        let config = try BibliotekConfig.load(
            SourceText(text: try W07.text("t0106/\(directory)/config.yaml"), file: "config.yaml"))
        let interfaces = try config.interfaces.map { location -> InterfaceText in
            guard case .file(let path) = location.source else {
                throw W07Failure("t0106/\(directory): only file: interfaces are used by the fixtures")
            }
            return InterfaceText(
                module: location.module, source: SourceText(text: try W07.text("t0106/\(directory)/\(path)"), file: path))
        }
        return try BibliotekGenerator.generate(
            interfaces: interfaces, config: config,
            selection: try BibliotekSelection.load(
                SourceText(text: try W07.text("t0106/\(directory)/selection.yaml"), file: "selection.yaml")),
            lexicon: try lexicon(), sdkVersion: "fixture")
    }
}
