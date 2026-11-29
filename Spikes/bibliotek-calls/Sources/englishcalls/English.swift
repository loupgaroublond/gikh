// A target of its own, so that its errors are reported even when the Yiddish calls fail too.
// English calls that must keep compiling, and resolve to the originals, with `import ביבליאָטעק` present
// (D-0057 item 1). The review found each of the view calls ambiguous (evidence/W07/review.md, F2).
import ביבליאָטעק

@MainActor public func englishViews() {
    _ = Text("a")
    _ = Spacer()
    _ = Capsule()
    _ = HStack { Text("a") }
    _ = VStack { Text("a"); Text("b") }
    _ = List { Text("a") }
    _ = Button("a") { }
    _ = Button("a", action: { })
    // A title in a String variable: SwiftUI's own StringProtocol overloads are @_disfavoredOverload, so a
    // wrapper of them, disfavored too, would tie with them (D-0057 item 1: such originals are not wrapped).
    let title = "a"
    _ = Button(title) { }
    _ = Text(title)
    // More view initializers with builder closures (label-free calls through the same overload sets).
    let items = [Row(id: 1, name: "a")]
    _ = ForEach(items) { Text($0.name) }
    _ = List(items) { Text($0.name) }
    _ = ScrollView { Text("a") }
    _ = NavigationStack { Text("a") }
    _ = Section("a") { Text("b") }
    _ = Form { Text("a") }
    _ = ZStack { Text("a") }
    _ = GeometryReader { _ in Text("a") }
    _ = Toggle("a", isOn: .constant(true))
    _ = Label("a", systemImage: "star")
    _ = Chart { BarMark(x: .value("a", 1), y: .value("b", 2)) }
    _ = AxisGridLine()
    _ = Binding(get: { 1 }, set: { _ in })
}

/// Static members of classes, whose wrappers forward through the type's name (D-0058): with `Self.<member>`
/// a @_transparent wrapper crashes swift-frontend 6.4.2 when it is called.
public func englishClassStatics() -> [String] {
    [
        String(describing: NSColor.clear),
        String(describing: NSColor.labelColor),
        String(Bundle.main === Bundle.main),
        String(FileManager.default === FileManager.default),
        String(ProcessInfo.processInfo === ProcessInfo.processInfo),
        String(URLSession.shared === URLSession.shared),
        NSFont.monospacedSystemFont(ofSize: 12, weight: .regular).fontName,
    ]
}

public struct Row: Identifiable, Sendable {
    public let id: Int
    public var name: String
    public init(id: Int, name: String) {
        self.id = id
        self.name = name
    }
}

/// The non-UI values, rendered as text, for comparison with yiddishValues(_:).
public func englishValues(_ file: URL) throws -> [String] {
    var values: [String] = []
    values.append(URL(fileURLWithPath: "/tmp/a b").path)
    values.append(URL(fileURLWithPath: "/tmp", isDirectory: true).absoluteString)
    values.append(URL(string: "https://example.com/x")?.absoluteString ?? "nil")
    let data = try Data(contentsOf: file)
    values.append(String(data.count))
    values.append(try String(contentsOf: file, encoding: .utf8))
    values.append(String(data: data, encoding: .utf8) ?? "nil")
    var counts: [String: Int] = [:]
    for word in ["a", "b", "a"] { counts[word, default: 0] += 1 }
    values.append(counts.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: ","))
    values.append([1, 2, 3].filter { $0 > 1 }.map(String.init).joined(separator: ","))
    values.append(String(describing: SortDescriptor(\Row.name).order))
    values.append(String(max(1, 2)))
    values.append(String(ObjCBool(true).boolValue))
    values.append(String(describing: sin(CGFloat(0))))
    values.append(UTType.folder.identifier)
    _ = BounceSymbolEffect.bounce
    _ = ObservationRegistrar()
    _ = AnnotationPosition.bottom
    values.append(String(describing: Schema.Relationship.DeleteRule.cascade))
    _ = NameSpecification.shortAndLong
    return values
}
