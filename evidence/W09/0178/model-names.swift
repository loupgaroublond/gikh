// Task 0178: the smallest SwiftData program that fails in the Yiddish spelling and passes in English.
// Build:  xcrun swiftc -o en model-names.swift            (English names)
//         xcrun swiftc -D YI -o yi model-names.swift      (the app's Mode C names, as Mode C declares them)
//         xcrun swiftc -D ATTR -o attr model-names.swift  (English class names, Yiddish property names)
// Needs no screen and no store on disk (isStoredInMemoryOnly: SwiftData still uses its SQLite store, at /dev/null).
import SwiftData
#if YI
@Model final class ״מחבר { var נאָמען: String = ""; init() {} }
@Model final class ״בוך { var טיטל: String = ""; init() {} }
let schema = Schema([״מחבר.self, ״בוך.self])
#elseif ATTR
@Model final class Author { var נאָמען: String = ""; var געבורט־יאָר: Int = 0; init() {} }
@Model final class Book { var טיטל: String = ""; init() {} }
let schema = Schema([Author.self, Book.self])
#else
@Model final class Author { var name: String = ""; init() {} }
@Model final class Book { var title: String = ""; init() {} }
let schema = Schema([Author.self, Book.self])
#endif
print("entities:", schema.entities.map(\.name))
do {
    _ = try ModelContainer(for: schema, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    print("ok")
} catch { print("error:", error) }
