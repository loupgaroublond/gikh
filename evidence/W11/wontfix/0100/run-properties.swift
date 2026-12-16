// Task 0100, behaviour proof (what task 0227 leaves): PROPERTIES inside the Yiddish #״פּרעדיקאַט, through the library's
// wrapper properties. They compile; SwiftData's fetch cannot map the wrapper's key path and stops the process.
// Each predicate runs in its own child process so that the parent can print what happened. In-memory store, no window.
import SwiftData
import Foundation
import _גיך_דאַטן
import PredLib

@Model final class Book { var title: String = ""; init(title: String) { self.title = title } }

@MainActor func fetchCount(member: String, yiddish: Bool) throws -> Int {
    let container = try ModelContainer(for: Book.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    let ctx = container.mainContext
    let a = Book(title: ""), b = Book(title: "x")
    ctx.insert(a); ctx.insert(b); try ctx.save()
    let id = a.persistentModelID
    let p: Predicate<Book>
    switch (member, yiddish) {
    case ("isEmpty", false): p = #Predicate<Book> { $0.title.isEmpty }
    case ("isEmpty", true): p = #״פּרעדיקאַט<Book> { $0.title.איז־לײדיק }
    case ("persistentModelID", false): p = #Predicate<Book> { $0.persistentModelID == id }
    default: p = #״פּרעדיקאַט<Book> { $0.בלײַביק־מאָדעל־אי״ד == id }
    }
    return try ctx.fetch(FetchDescriptor<Book>(predicate: p)).count
}

let args = CommandLine.arguments
if args.count == 3 {   // child: `run <member> <en|yi>`
    MainActor.assumeIsolated { print("rows:", try! fetchCount(member: args[1], yiddish: args[2] == "yi")) }
    exit(0)
}

func child(_ member: String, _ variant: String) -> String {
    let p = Process(); p.executableURL = URL(fileURLWithPath: args[0]); p.arguments = [member, variant]
    let out = Pipe(), err = Pipe(); p.standardOutput = out; p.standardError = err
    try! p.run(); p.waitUntilExit()
    let o = String(decoding: out.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
    let e = String(decoding: err.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
    if p.terminationStatus == 0 { return o }
    return "crashed (\(p.terminationReason == .uncaughtSignal ? "signal" : "exit") \(p.terminationStatus)): " + (e.split(separator: "\n").last.map(String.init) ?? "")
}
for member in ["isEmpty", "persistentModelID"] {
    let en = child(member, "en"), yi = child(member, "yi")
    print("\(member): English predicate: \(en)")
    print("\(member): Yiddish predicate: \(yi)")
    if en != yi { print("DIFFERENT: `\(member)` written through its Yiddish wrapper inside #״פּרעדיקאַט does not fetch like `\(member)`: English \(en); Yiddish \(yi)") }
}
