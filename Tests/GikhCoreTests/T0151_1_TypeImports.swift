// Task 0151, the generator side (report: evidence/W09/0151-tests-report.md). The compiler crash on the Mode C of
// swiftui and charts comes from the Foundation wrapper module being compiled without the Swift module
// CoreGraphics loaded: there the Clang importer types the C field `CGSize.height` as `Double`, and a client that
// has CoreGraphics loaded reads the wrapper's serialized body with the field typed `CGFloat`.
//
// What these tests pin is the proposed rule, on a fixture (no SDK, no subprocess): the configuration has an
// optional top-level list
//
//     typeImports:
//       - {type: Scalar, module: Graphics}
//
// and a wrapper module whose generated declarations name `type` (as a whole identifier, any qualification) gets a
// plain `import <module>` among its other imports (BG §7.4: sorted by Unicode scalars, written once), unless
// `module` is one of the group's own modules. No Swift API is assumed beyond what the head has; the new key is
// read from the configuration text.
//
// Fixture: Tests/Fixtures/T0151/imports/ (Base stands for the Foundation group, Graphics for CoreGraphics).
// RED at the head: `typeImports` is an unknown key, so every test here fails on `BibliotekConfig.load`.

import Testing
import GikhCore

@Suite struct T0151_1_TypeImports {

    static let fixture = GenFixture(area: "T0151")

    static func generation(config name: String = "config.yaml") throws -> BibliotekGeneration {
        let config = try BibliotekConfig.load(SourceText(text: try fixture.text("imports/\(name)"), file: name))
        let interfaces = try config.interfaces.map { location -> InterfaceText in
            guard case .file(let path) = location.source else {
                throw GenFixtureFailure("T0151/imports: only file: interfaces are used")
            }
            return InterfaceText(
                module: location.module, source: SourceText(text: try fixture.text("imports/\(path)"), file: path))
        }
        return try BibliotekGenerator.generate(
            interfaces: interfaces, config: config,
            selection: try BibliotekSelection.load(
                SourceText(text: try fixture.text("imports/selection.yaml"), file: "selection.yaml")),
            lexicon: try fixture.lexicon(), sdkVersion: "fixture")
    }

    /// The generated file that `@_exported import`s the SDK module `module` (the wrapper of its group).
    static func wrapper(of module: String, in generation: BibliotekGeneration) throws -> GeneratedFile {
        try GenFixture.file(generation, containing: "@_exported import \(module)\n")
    }

    /// The import lines of a generated file that are not `@_exported`, in file order.
    static func plainImports(_ file: GeneratedFile) -> [String] {
        file.text.split(separator: "\n", omittingEmptySubsequences: true).map(String.init).filter {
            $0.hasPrefix("import ") || $0.hasPrefix("@preconcurrency import ")
        }
    }

    @Test func theModuleWhoseWrappersNameTheTypeImportsItsModule() throws {
        let file = try Self.wrapper(of: "Base", in: try Self.generation())
        // The shape at risk is there: the wrapper of a field whose type is the listed one.
        #expect(W07Review.count("self.height", in: file.text) == 3, "getter, setter and _modify of Size.height")
        #expect(Self.plainImports(file) == ["import Graphics", "import Swift"], "\(Self.plainImports(file))")
        // Plain, never re-exported: the wrapper module of Graphics depends on this one.
        #expect(W07Review.count("@_exported import Graphics", in: file.text) == 0)
    }

    @Test func theImportIsWrittenBeforeTheFirstDeclaration() throws {
        let file = try Self.wrapper(of: "Base", in: try Self.generation())
        let lines = file.text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        let importLine = lines.firstIndex(of: "import Graphics")
        let firstDeclaration = lines.firstIndex { $0.hasPrefix("public ") || $0.hasPrefix("extension ") }
        #expect(importLine != nil && firstDeclaration != nil)
        if let importLine, let firstDeclaration { #expect(importLine < firstDeclaration) }
    }

    @Test func aModuleThatNeverNamesTheTypeIsUnchanged() throws {
        // `ScalarField` is another identifier: the type is matched as a whole token.
        let file = try Self.wrapper(of: "Plain", in: try Self.generation())
        #expect(W07Review.count("ScalarField", in: file.text) > 0)
        #expect(Self.plainImports(file) == ["import Base", "import Swift"], "\(Self.plainImports(file))")
        #expect(W07Review.count("Graphics", in: file.text) == 0)
    }

    @Test func theGroupThatOwnsTheModuleImportsItOnlyAsExported() throws {
        let file = try Self.wrapper(of: "Graphics", in: try Self.generation())
        #expect(W07Review.count("Base::Scalar", in: file.text) > 0, "the wrapper names the type")
        #expect(W07Review.count("import Graphics\n", in: file.text) == 1, "only the @_exported line")
        #expect(Self.plainImports(file) == ["import Base", "import Swift"], "\(Self.plainImports(file))")
    }

    @Test func aModuleWhoseInterfaceAlreadyImportsItWritesItOnce() throws {
        let file = try Self.wrapper(of: "Plots", in: try Self.generation())
        #expect(W07Review.count("Base::Scalar", in: file.text) > 0, "the wrapper names the type")
        #expect(
            Self.plainImports(file) == ["import Base", "import Graphics", "import Swift"], "\(Self.plainImports(file))")
    }

    @Test func nothingElseChanges() throws {
        // The rule adds one line to one file of this fixture and touches neither a declaration nor the manifest.
        let with = try Self.generation()
        let without = try Self.generation(config: "config-without-rule.yaml")
        #expect(with.files.map(\.path) == without.files.map(\.path))
        #expect(with.manifest == without.manifest)
        var changed: [String] = []
        for (a, b) in zip(with.files, without.files) where a.text != b.text {
            changed.append(a.path)
            let added = a.text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
            let before = b.text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
            #expect(added.filter { $0 != "import Graphics" } == before, "\(a.path): more than the import line differs")
            #expect(added.count == before.count + 1)
        }
        #expect(changed.count == 1, "\(changed)")
        let base = try Self.wrapper(of: "Base", in: with)
        #expect(changed.first.map { scalars($0) } == scalars(base.path))
    }

    @Test func aMalformedItemIsRejectedAtItsLine() {
        func load(_ item: String) throws -> BibliotekConfig {
            let text = """
                format: 1
                deploymentTarget: "27.0"
                umbrella: ביבליאטעק
                groups:
                  - {english: Base, modules: [Base], reexports: []}
                interfaces:
                  - {module: Base, file: Base.swiftinterface}
                typeImports:
                \(item)
                fallbackTasks:
                  - {class: requirement, task: "0901"}
                  - {class: override, task: "0902"}
                  - {class: enum-case-pattern, task: "0903"}
                  - {class: variadic, task: "0904"}
                  - {class: untranslated, task: "0905"}
                  - {class: unsupported, task: "0906"}

                """
            return try BibliotekConfig.load(SourceText(text: text, file: "t.yaml"))
        }
        let at9 = Loc(file: "t.yaml", line: 9)
        expectBibliotekError(.unknownKey(at9, key: "extra"), "an extra key") {
            try load("  - {type: Scalar, module: Graphics, extra: 1}")
        }
        expectBibliotekError(.missingKey(at9, key: "module"), "no module") {
            try load("  - {type: Scalar}")
        }
        expectBibliotekError(.missingKey(at9, key: "type"), "no type") {
            try load("  - {module: Graphics}")
        }
        expectBibliotekError(.invalidValue(at9, key: "type", problem: "not an identifier"), "a type that is no identifier") {
            try load("  - {type: \"Base.Scalar\", module: Graphics}")
        }
        expectBibliotekError(.invalidValue(at9, key: "module", problem: "not an identifier"), "a module that is no identifier") {
            try load("  - {type: Scalar, module: \"Graphics.Core\"}")
        }
    }
}
