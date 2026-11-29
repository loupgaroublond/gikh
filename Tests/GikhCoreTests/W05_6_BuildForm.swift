// W05.6: the build tools accept only build form (fmt form without the spelling step).
// Plan: docs/w05-test-plan.md section 7 (1 firstDifference, 2 lexer errors, 3 the error line).
// Fixtures: Tests/Fixtures/W05/verify and the round-trip corpus. The build itself is checked by
// scripts/checks/W05.6.sh.

import Testing
import GikhCore

@Suite struct W05_6_BuildForm {

    /// Checks that `position` is a real position of `text` (its offsets, line and column agree
    /// with the independent oracle) at `line`:`column`.
    static func expectPosition(
        _ position: TextPosition?, in text: String, line: Int, column: Int, _ context: String,
        sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) {
        guard let position else {
            Issue.record("\(context): nil, expected \(line):\(column)", sourceLocation: sourceLocation)
            return
        }
        #expect(position.line == line && position.column == column,
            "\(context): \(position.line):\(position.column), expected \(line):\(column)", sourceLocation: sourceLocation)
        let oracle = w03Positions(Array(text.unicodeScalars))
        if position.offset >= 0, position.offset < oracle.count {
            #expect(fp(oracle[position.offset]) == fp(position), "\(context): inconsistent position", sourceLocation: sourceLocation)
        } else {
            Issue.record("\(context): offset \(position.offset) out of range", sourceLocation: sourceLocation)
        }
    }

    // MARK: 1. firstDifference

    @Test(arguments: [("unformatted", 1, 1), ("misplaced", 2, 1), ("presentation-form", 1, 7)])
    func aFileNotInBuildFormHasItsFirstDifference(name: String, line: Int, column: Int) throws {
        let text = try W05.fixture("verify/\(name).gikh")
        Self.expectPosition(try BuildForm.firstDifference(text), in: text, line: line, column: column, name)
    }

    @Test(arguments: ["variant", "latin-keyword"])
    func aFileInBuildFormHasNone(name: String) throws {
        let text = try W05.fixture("verify/\(name).gikh")
        let difference = try BuildForm.firstDifference(text)
        #expect(difference == nil, "\(name): \(difference.map { fp($0) } ?? "")")
    }

    @Test(arguments: W05.expectedFiles)
    func everyRoundTripTextIsInBuildForm(file: String) throws {
        let difference = try BuildForm.firstDifference(try W05.fixture(file))
        #expect(difference == nil, "\(file): \(difference.map { fp($0) } ?? "")")
    }

    @Test func theEmptyTextIsInBuildForm() throws {
        #expect(try BuildForm.firstDifference("") == nil)
    }

    // MARK: 2. Lexer errors are thrown

    @Test func aMarkerInsideATokenIsThrown() throws {
        let text = try W05.fixture("verify/inside-token.gikh")
        do {
            let result = try BuildForm.firstDifference(text)
            Issue.record("expected markerInsideToken, got \(result.map { fp($0) } ?? "nil")")
        } catch {
            guard case .markerInsideToken(let marker, let position) = error else {
                Issue.record("expected markerInsideToken, got \(fp(error))")
                return
            }
            #expect(marker == "\u{2066}")
            Self.expectPosition(position, in: text, line: 3, column: 16, "inside-token")
            let scalarsOfText = Array(text.unicodeScalars)
            if position.offset >= 0, position.offset < scalarsOfText.count {
                #expect(scalarsOfText[position.offset] == "\u{2066}", "inside-token: the position is not the marker's")
            }
        }
    }

    // MARK: 3. The error line

    @Test func theErrorLineNamesTheFileAndSaysToRunFmt() {
        let line = BuildForm.errorLine(input: "/p/main.gikh", position: TextPosition(offset: 40, utf8Offset: 70, line: 2, column: 1))
        expectScalars(line, "/p/main.gikh:2:1: error: this file is not in gikh fmt form; run: gikh fmt /p/main.gikh", "error line")
    }
}
