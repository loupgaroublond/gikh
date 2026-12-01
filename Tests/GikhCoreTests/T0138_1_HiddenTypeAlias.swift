// Task 0138 (plan P3): `NSRange(_:in:)`. Both Foundation interfaces declare it in `extension Foundation::_NSRange`,
// and the Clang-side one also has `public typealias NSRange = Foundation._NSRange`. The reader drops every
// extension of an underscored type, so `Foundation.NSRange init(_:in:)` (the namespace the compiler's index
// gives, and the one a selection must use) is "in no interface".
//
// The rule (evidence/W07/gen2-tests-report.md §2.2): a public, non-generic top-level `typealias A = M._T`, where
// `_T` is an underscored type of the interface's own module, makes the members of every `extension _T` of that
// interface count in the namespace of `A`, once per alias, like the members of a hidden protocol count for its
// conformers (BG §6.1). The wrapper is emitted in `extension M::A`, the rest copied as for any member. Nothing
// else changes: a hidden type without a public alias stays uncounted, the underscored name is no namespace, and
// an alias of a public type duplicates nothing.
//
// Fixture: Tests/Fixtures/T0138/alias/ (`_Span`/`Span` stand for `_NSRange`/`NSRange`; one extension is written
// `Kit._Span`, as the Clang-side interfaces qualify, the others `Kit::_Span`).
// At the head (c24daea3) the first five tests fail with `selectedSymbolNotFound` for a `Kit.Span` member.

import Testing
import GikhCore

@Suite struct T0138_1_HiddenTypeAlias {

    static func generation() throws -> BibliotekGeneration { try GenFixture.t0138.generate("alias") }

    @Test func theMembersOfTheHiddenTypesExtensionsAreEntriesOfTheAlias() throws {
        let rows = GenFixture.entryRows(try Self.generation().manifest, namespace: "Kit.Span")
        #expect(
            rows == [
                GenFixture.entryRow("Kit.Span", "init(_:in:)", "(_:אין:)", "init"),
                GenFixture.entryRow("Kit.Span", "union(_:)", "פאראיין(_:)", "func"),
                GenFixture.entryRow("Kit.Span", "upper", "אויבן", "var"),
                GenFixture.entryRow("Kit.Span", "whole(of:)", "גאנץ(פון:)", "func"),
            ])
    }

    @Test func everyOverloadOfTheSignatureIsWrappedInAnExtensionOfTheAlias() throws {
        let blocks = GenFixture.blocks(try Self.generation(), containing: "אין target")
        #expect(
            blocks == [
                """
                extension Kit::Span {
                    @available(macOS 10.10, *)
                    @_transparent public init<S>(_ region: Swift::Int, אין target: S) where S : Swift::StringProtocol {
                        self.init(region, in: target)
                    }
                }
                """,
                """
                extension Kit::Span {
                    @available(macOS 10.10, *)
                    @_transparent public init(_ region: Swift::Int, אין target: Swift::Int) {
                        self.init(region, in: target)
                    }
                }
                """,
            ], "\(blocks)")
    }

    @Test func aMethodAStaticMethodAndAPropertyForwardAsOnAnyType() throws {
        let generation = try Self.generation()
        #expect(
            GenFixture.blocks(generation, containing: "func פאראיין(") == [
                """
                extension Kit::Span {
                    @available(macOS 10.10, *)
                    @_transparent public func פאראיין(_ other: Kit::Span) -> Kit::Span {
                        self.union(other)
                    }
                }
                """
            ])
        #expect(
            GenFixture.blocks(generation, containing: "static func גאנץ(") == [
                """
                extension Kit::Span {
                    @available(macOS 10.10, *)
                    @_transparent public static func גאנץ(פון text: Swift::String) -> Kit::Span {
                        Self.whole(of: text)
                    }
                }
                """
            ])
        // The extension written `Kit._Span` (Clang-side qualification) counts like the ones written `Kit::_Span`.
        #expect(
            GenFixture.blocks(generation, containing: "var אויבן:") == [
                """
                extension Kit::Span {
                    public var אויבן: Swift::Int {
                        @_transparent get {
                            self.upper
                        }
                    }
                }
                """
            ])
    }

    @Test func theUnderscoredNameIsWrittenNowhere() throws {
        let generation = try Self.generation()
        for file in generation.files {
            #expect(W07Review.count("_Span", in: file.text) == 0, "\(file.path) names the hidden type")
        }
        #expect(W07Review.count("_Span", in: generation.manifest.text) == 0, "the manifest names the hidden type")
    }

    @Test func anInitializerWithoutLabelsOnTheAliasNeedsNoRename() throws {
        // `init?(_ text:)`: selected through the alias, it is `no-rename-needed` like any all-`_` initializer.
        // `Kit.App init()` (task 0138's third item: a protocol's `init()` requirement) is the same and is so at
        // the head already; the scan counts that reason as covered.
        #expect(
            GenFixture.unwrappedRows(try Self.generation().manifest) == [
                "Kit.App init() no-rename-needed",
                "Kit.Span init(_:) no-rename-needed",
            ])
    }

    // The three guards below pass at the head and must keep passing: the rule opens one door only.

    static func notFound(_ selection: String) -> (namespace: String, english: String)? {
        do {
            _ = try GenFixture.t0138.generate("alias", selection: selection)
            return nil
        } catch let error as BibliotekError {
            if case .selectedSymbolNotFound(let namespace, let english, _) = error { return (namespace.path, english.text) }
            return ("another BibliotekError", "\(error)")
        } catch {
            return ("another error", "\(error)")
        }
    }

    @Test func aHiddenTypeWithoutAPublicAliasStaysUncounted() {
        let found = Self.notFound("selection-hidden.yaml")
        #expect(found?.namespace == "Kit.Hidden" && found?.english == "touch(at:)", "\(String(describing: found))")
    }

    @Test func anAliasOfAPublicTypeDuplicatesNothing() {
        // `typealias Other = Kit::Plain`: `touch(at:)` is selected where it is declared (`Kit.Plain`, BG §5).
        let found = Self.notFound("selection-other.yaml")
        #expect(found?.namespace == "Kit.Other" && found?.english == "touch(at:)", "\(String(describing: found))")
    }

    @Test func theUnderscoredTypeIsNoNamespace() {
        let found = Self.notFound("selection-underscored.yaml")
        #expect(found?.namespace == "Kit._Span" && found?.english == "union(_:)", "\(String(describing: found))")
    }
}
