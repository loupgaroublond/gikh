// W06.3: B→A of a project that builds resolves a shared Yiddish word through the compiler's
// index. Plan: docs/w06-test-plan.md section 4.1 (the script check W06.3.sh is separate).
// Runs `xcrun swiftc -index-file` (a few seconds; no network, no GUI).
//
// This file and `W06.buildIndex` (W06Support.swift) are the only users of the index API
// (`CompilerIndex`, `CompilerIndexOccurrence`).

import Foundation
import Testing
import GikhCore

@Suite struct W06_3_Index {

    static let loadName = "לאדן(פון:)"

    static func standardized(_ path: String) -> String { URL(filePath: path).standardizedFileURL.path }

    @Test func bToAResolvesBothLoadsThroughTheIndex() throws {
        // 1. The store's Mode B and its project dictionary.
        let modeB = try W06.modeB("store/main.gikh.expected")
        let entries = try W06.storeEntries()

        // 2–4. Mode C, the map and the prelude written; swiftc -index-file (exit 0); the store read.
        let built = try W06.buildIndex(modeB)
        #expect(built.compile.status == 0, "swiftc: \(built.compile.standardError)")
        let main = built.mainSwiftPath

        // 4. Exactly one Mode C file for the gikhPath: <t>/main.swift, with B→C's map.
        #expect(built.modeCFiles.count == 1, "modeCFiles: \(built.modeCFiles.map { $0.swiftPath })")
        if let file = built.modeCFiles.first {
            #expect(
                W06.sameBytes(Self.standardized(file.swiftPath), main),
                "swiftPath \(W06.fp(file.swiftPath)) is not \(W06.fp(main))")
            W06.expectBytes(file.map.serialized(), built.modeC.sourceMap.serialized(), "the map of the Mode C file")
        }

        // 5. The two definitions differ; the four calls carry the USR of the right one.
        let inMain = built.index.occurrences.filter {
            W06.sameBytes(Self.standardized($0.file), main) && W06.sameBytes($0.name, Self.loadName)
        }
        let definitions = inMain.filter { $0.roles & 2 != 0 }.sorted { ($0.line, $0.column) < ($1.line, $1.column) }
        #expect(definitions.map(\.line) == [5, 13], "definitions of לאדן(פון:): \(definitions.map { ($0.line, $0.column) })")
        let calls = inMain.filter { $0.roles & 32 != 0 }.sorted { ($0.line, $0.column) < ($1.line, $1.column) }
        let callPositions = calls.map { [$0.line, $0.column] }
        #expect(callPositions == [[20, 27], [21, 31], [22, 57], [22, 93]], "calls of לאדן(פון:): \(callPositions)")
        if definitions.count == 2, calls.count == 4 {
            let box = definitions[0].usr
            let crate = definitions[1].usr
            #expect(box != crate, "the two definitions have the same USR \(box)")
            #expect(calls.map(\.usr) == [box, crate, box, crate], "call USRs \(calls.map(\.usr)); Box \(box), Crate \(crate)")
        }

        // 6. B→A with the index gives store/main.swift back, with no warning.
        let a = try BToA.transpile(
            modeB, gikhPath: W06.storeGikhPath, module: W06.storeModule,
            dictionaries: try W06.dictionaries(project: entries), index: built.index)
        W06.expectBytes(a.text, try W06.rawText("store/main.swift"), "B→A with the index")
        W06.expectLines(W06.warningLines(a.warnings, file: "main.gikh"), [], "B→A with the index: warnings")
    }
}
