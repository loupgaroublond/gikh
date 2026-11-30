// W07.8 (task 0108, D-0061 item 3): ordinary English code that check W07.8 compiles with -dump-ast twice, with
// and without `import ביבליאָטעק`, and whose resolved declarations (every `decl=` reference) must be identical.
// It is never built as a target. It exercises the overload sets the wrappers touch: localized-key vs String
// titles, trailing-closure initializers, defaults, subscripts with defaults, Foundation initializers.
import Charts
import Foundation
import Observation
import SwiftUI

@Observable final class Store {
    var items: [Row] = [Row(id: 1, name: "a", value: 2.0)]
    var title = "Rows"
    var counts: [String: Int] = [:]
    func count(_ words: [String]) {
        for word in words { counts[word, default: 0] += 1 }
    }
}

struct Row: Identifiable, Hashable {
    let id: Int
    var name: String
    var value: Double
}

struct SampleView: View {
    @State private var store = Store()
    @State private var on = false
    @State private var text = ""
    let action: () -> Void
    var body: some View {
        NavigationStack {
            List {
                Section("Literal") {
                    Text("a")
                    Text(store.title)
                    Text(verbatim: "v")
                    Label("lit", systemImage: "star")
                    Label(store.title, systemImage: "star")
                    Button("go") { action() }
                    Button(store.title) { action() }
                    Button("go", systemImage: "s", action: action)
                    Button("del", role: .destructive) { }
                    Toggle("on", isOn: $on)
                    Toggle(store.title, isOn: $on)
                    TextField("t", text: $text)
                }
                Section(store.title) {
                    ForEach(store.items) { row in
                        HStack {
                            Text(row.name)
                            Spacer()
                            Text(row.value, format: .number)
                        }
                    }
                }
                Section {
                    Chart(store.items) { row in
                        BarMark(x: .value("Name", row.name), y: .value("Value", row.value))
                    }
                    .frame(height: 100)
                }
            }
            .navigationTitle("Sample")
            .toolbar {
                ToolbarItem { Button("add") { store.items.append(Row(id: 2, name: "b", value: 1)) } }
            }
        }
        .onAppear(perform: action)
        .navigationTitle(store.title)
    }
}

struct Spaced: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Capsule()
            Spacer()
            Spacer(minLength: 2)
            ZStack { Color.red }
            GeometryReader { proxy in Text("\(proxy.size.width)") }
            ScrollView { Text("s") }
            Group { Text("g") }
            Image(systemName: "star")
        }
    }
}

func foundation(_ path: String) throws -> [String] {
    let url = URL(fileURLWithPath: path)
    let directory = URL(fileURLWithPath: "/tmp", isDirectory: true)
    let parsed = URL(string: "https://example.com")
    let data = try Data(contentsOf: url)
    let text = try String(contentsOf: url, encoding: .utf8)
    let decoded = String(data: data, encoding: .utf8)
    var counts: [String: Int] = [:]
    for word in text.split(separator: " ") { counts[String(word), default: 0] += 1 }
    let sorted = counts.keys.sorted().filter { !$0.isEmpty }.map { $0.uppercased() }
    let joined = sorted.joined(separator: ",")
    let formatter = DateFormatter()
    formatter.dateStyle = .medium
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    let json = try encoder.encode(counts)
    let descriptor = SortDescriptor(\Row.name)
    return [url.path, directory.absoluteString, parsed?.host() ?? "", decoded ?? "", joined, formatter.string(from: Date()),
            String(json.count), String(describing: descriptor.order), String(max(1, 2)), String(min(1.0, 2.0)),
            FileManager.default.currentDirectoryPath, ProcessInfo.processInfo.processName]
}
