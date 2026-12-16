// W07 skeleton: dictionary 5, macros and Objective-C selectors (W07.6).
// Specification: docs/bibliotek-generator.md (cited as BG §12).

/// Dictionary 5, `bibliotek/macros-and-selectors.yaml`, bundled with Gikh.
///
/// Every entry is a fallback: B→C writes the English name in Mode C (BG §12.3), and each entry
/// names the `fallback` task that tracks it.
public enum MacroSelectorDictionary {

    /// The namespace of every macro entry: macro names are looked up wherever an attribute
    /// (`@״מאָדעל`) or a freestanding macro (`#״פּרעדיקאַט`) is used.
    public static let macroNamespace = Namespace("#macro")

    /// The namespace of the selector entries for methods of `type`, a dictionary-2 type
    /// namespace: `selectorNamespace(of: Namespace("AppKit.NSApplication"))` is
    /// `#selector.AppKit.NSApplication`.
    public static func selectorNamespace(of type: Namespace) -> Namespace {
        Namespace("#selector." + type.path)
    }

    /// Built-in attributes B→C writes in English (`@escaping`): section `attributes:` (W09 P10).
    public static let attributeNamespace = Namespace("#attribute")
    /// Argument labels of declarations the compiler supplies (`subscript(keyPath:)`): section
    /// `builtin-labels:` (W09 P9).
    public static let builtinLabelNamespace = Namespace("#builtin-label")
    /// Tuple labels declared by frameworks (`offset`, `element`): section `tuple-labels:` (W09 P11).
    public static let tupleLabelNamespace = Namespace("#tuple-label")
    /// The names Swift binds implicitly (`error`, `newValue`, `oldValue`): section
    /// `implicit-names:` (W09 P8). Not fallbacks: Mode C writes the binding out in Yiddish, so
    /// these entries carry no task.
    public static let implicitNameNamespace = Namespace("#implicit-name")

    /// The namespace of the `key-path-roots:` entries for `type` (task 0156, D-0127 item 4):
    /// `keyPathRootNamespace(of: Namespace("SwiftUI.EnvironmentValues"))` is
    /// `#key-path-root.SwiftUI.EnvironmentValues`. An entry names an attribute (no labels) or a
    /// method (with labels) whose first argument is a key path rooted at `type`. Not fallbacks
    /// themselves: these entries carry no task.
    public static func keyPathRootNamespace(of type: Namespace) -> Namespace {
        Namespace(keyPathRootPrefix + type.path)
    }
    static let keyPathRootPrefix = "#key-path-root."

    /// The only English names an `implicit-names:` entry may have.
    public static let implicitNames = ["error", "newValue", "oldValue"]

    /// The optional sections after `macros` and `selectors`, in loading order.
    static let nameSections: [(key: String, namespace: Namespace)] = [
        ("attributes", attributeNamespace), ("builtin-labels", builtinLabelNamespace),
        ("tuple-labels", tupleLabelNamespace), ("implicit-names", implicitNameNamespace),
    ]

    /// One loaded entry: the dictionary entry and the task that tracks it.
    public struct Entry: Hashable, Sendable {
        public var entry: DictionaryEntry
        /// The task file id, `"0052"`; empty for an implicit name and for a key-path root.
        public var task: String
        /// `arguments: english`: inside this macro's arguments, members of ביבליאטעק types are
        /// written in English (BG §12.3). Always false for selectors.
        public var argumentsInEnglish: Bool
        /// Task 0227, section `library-macros:` (BG §12.1c): ביבליאָטעק declares this macro under its
        /// Yiddish name, so B→C keeps the name (no fallback); `task` is then the task of the
        /// English arguments only (`arguments-task`), empty when there is none.
        public var keepsName: Bool
        /// The `module:` of a macro entry (a group of the configuration); empty for other entries.
        public var module: String

        public init(entry: DictionaryEntry, task: String, argumentsInEnglish: Bool, keepsName: Bool = false, module: String = "") {
            self.entry = entry
            self.task = task
            self.argumentsInEnglish = argumentsInEnglish
            self.keepsName = keepsName
            self.module = module
        }
    }

    /// Loads and validates dictionary 5 (BG §12.1): `macros` entries first, then `library-macros`
    /// (task 0227), then `selectors`, then
    /// the optional `attributes`, `builtin-labels`, `tuple-labels`, `implicit-names` and
    /// `key-path-roots`, each in file order, with `dictionary: .macrosAndSelectors` and the `-` line as location.
    /// Then the entries go through ``NameMap/init(entries:)`` (a failure is
    /// ``BibliotekError/nameMap(_:)``); callers merge them with dictionaries 1–3 in one ``NameMap``.
    public static func load(_ source: SourceText) throws(BibliotekError) -> [Entry] {
        try MacroSelectorLoader.load(source)
    }
}
