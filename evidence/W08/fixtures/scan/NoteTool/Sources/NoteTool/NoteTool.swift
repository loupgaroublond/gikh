import Foundation

struct Note: Codable, CustomStringConvertible {
    var title: String
    var created: Date

    var description: String {
        title.uppercased()
    }
}

@main
struct NoteTool {
    static func main() throws {
        let manager = FileManager.default
        let url = URL(fileURLWithPath: "/tmp/notes.json")
        let note = Note(title: "first note", created: Date())
        let data = try JSONEncoder().encode([note])
        try data.write(to: url)
        let words = note.title.split(separator: " ").map { String($0) }
        print(manager.fileExists(atPath: url.path), words.count, terminator: "\n")
    }
}
