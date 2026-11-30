// Shared helpers for the W07 second-review tests (task 0108, D-0061): runs of the generator on the small
// fixtures under Tests/Fixtures/W07/review2/. Rules as in W07Support.swift and W07ReviewSupport.swift
// (scalars and bytes, `\u{...}` with braces only, no swift-syntax, no subprocess, fixtures only).

import Foundation
import Testing
import GikhCore

enum W07Review2 {
    static func lexicon() throws -> Lexicon {
        try Lexicon.load(
            canonical: SourceText(text: try W07.text("review2/lexicon/canonical.yaml"), file: "canonical.yaml"),
            suggested: SourceText(text: try W07.text("review2/lexicon/suggested.yaml"), file: "suggested.yaml"),
            candidates: SourceText(text: try W07.text("review2/lexicon/candidates.yaml"), file: "candidates.yaml"))
    }

    static func config(_ directory: String) throws -> BibliotekConfig {
        try BibliotekConfig.load(SourceText(text: try W07.text("review2/\(directory)/config.yaml"), file: "config.yaml"))
    }

    /// The generator on one fixture directory under review2/, its interfaces as the configuration names them.
    static func generate(_ directory: String) throws -> BibliotekGeneration {
        let config = try config(directory)
        let interfaces = try config.interfaces.map { location -> InterfaceText in
            guard case .file(let path) = location.source else {
                throw W07Failure("review2/\(directory): only file: interfaces are used by the fixtures")
            }
            return InterfaceText(
                module: location.module, source: SourceText(text: try W07.text("review2/\(directory)/\(path)"), file: path))
        }
        return try BibliotekGenerator.generate(
            interfaces: interfaces, config: config,
            selection: try BibliotekSelection.load(
                SourceText(text: try W07.text("review2/\(directory)/selection.yaml"), file: "selection.yaml")),
            lexicon: try lexicon(), sdkVersion: "fixture")
    }
}
