// Headless proof (task 0214): the Yiddish swiftdata app's generated Mode C models in a ModelContainer.
import Foundation
import SwiftData

func run(_ label: String, _ configuration: ModelConfiguration) throws {
    let schema = Schema([Author.self, Tag.self, Book.self])
    for entity in schema.entities.sorted(by: { $0.name < $1.name }) {
        print("\(label): entity \(entity.name): \(entity.properties.map(\.name).sorted().joined(separator: ","))")
    }
    let container = try ModelContainer(for: schema, configurations: configuration)
    let context = ModelContext(container)
    let writer = ״מחבר(נאָמען: "אסתר", געבורט־יאָר: 1950)
    let tag = ״עטיקעט(נאָמען: "ראָמאַן")
    let long = ״בוך(טיטל: "לאַנג", זײַט־צאָל: 400)
    let short = ״בוך(טיטל: "קורץ", זײַט־צאָל: 40)
    for object in [writer, tag, long, short] as [any PersistentModel] { context.insert(object) }
    long.מחבר = writer
    long.עטיקעטן = [tag]
    long.אָפּשאַצונג = 5
    try context.save()
    let found = try context.fetch(FetchDescriptor<Book>(
        predicate: #Predicate { $0.pageCount >= 100 }, sortBy: [SortDescriptor(\Book.title)]))
    print("\(label): found \(found.map(\.טיטל)) author \(found.first?.מחבר?.נאָמען ?? "?") books of author \(writer.ביכער.count) tags \(found.first?.עטיקעטן.map(\.נאָמען) ?? [])")
}

do {
    try run("memory", ModelConfiguration(isStoredInMemoryOnly: true))
    let url = URL(fileURLWithPath: CommandLine.arguments[1]).appendingPathComponent("store.sqlite")
    try run("disk", ModelConfiguration(url: url))
    let reopened = try ModelContainer(for: Author.self, Tag.self, Book.self, configurations: ModelConfiguration(url: url))
    let books = try ModelContext(reopened).fetch(FetchDescriptor<Book>(sortBy: [SortDescriptor(\Book.pageCount)]))
    print("disk reopened: \(books.map { "\($0.טיטל)/\($0.זײַט־צאָל)/\($0.אָפּשאַצונג)" })")
    print("PASS")
} catch {
    print("FAIL \(error)")
    exit(1)
}
