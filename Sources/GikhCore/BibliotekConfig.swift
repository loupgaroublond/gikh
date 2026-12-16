// W07 skeleton: the generator's inputs other than the lexicon: the configuration
// (bibliotek/config.yaml), the selection (bibliotek/selection.yaml) and interface texts.
// Specification: docs/bibliotek-generator.md (cited as BG §N).

/// One wrapper module: a framework as a developer imports it (`SwiftUI`), the Swift modules
/// whose declarations it wraps (`SwiftUI`, `SwiftUICore`), and the other groups it re-exports.
public struct WrapperGroup: Hashable, Sendable {
    /// The English module name a developer imports, and the first component of every
    /// namespace this group's declarations get (BG §6.2).
    public var english: String
    /// The modules whose interfaces this group wraps, in reading order. The first is the one
    /// a developer imports. Each is `@_exported import`ed by the wrapper module.
    public var modules: [String]
    /// English names of other groups whose wrapper modules this one `@_exported import`s.
    public var reexports: [String]

    public init(english: String, modules: [String], reexports: [String]) {
        self.english = english
        self.modules = modules
        self.reexports = reexports
    }
}

/// One `typeImports:` item of the configuration (BG §4, D-0123): a wrapper module whose generated
/// declarations name `type` is compiled with `module` loaded.
public struct TypeImport: Hashable, Sendable {
    /// The type's unqualified name (`CGFloat`).
    public var type: String
    /// The module to import (`CoreGraphics`).
    public var module: String
    public init(type: String, module: String) {
        self.type = type
        self.module = module
    }
}

/// Where the CLI finds one module's interface text (BG §4). The generator itself only sees
/// ``InterfaceText`` values; this is for `gikh bridge`.
public enum InterfaceSource: Hashable, Sendable {
    /// `<sdk>/<path>`: an Apple `.swiftinterface` (Swift overlay or pure Swift framework).
    case sdkSwiftInterface(path: String)
    /// The output of `xcrun swift-synthesize-interface -module-name <module>` for a Clang
    /// (Objective-C or C) module (BG §3.2).
    case clangSynthesized
    /// A committed interface file in the repository (packages, such as ArgumentParser).
    case file(path: String)
}

/// One `interfaces:` item of the configuration.
public struct InterfaceLocation: Hashable, Sendable {
    public var module: String
    public var source: InterfaceSource
    /// For a Clang module: the path of one submodule below `module` (`_stdlib` of `_DarwinFoundation3`),
    /// synthesized on its own (`-module-name <module>.<submodule>`, without `-include-submodules`), its
    /// declarations counted as `module`'s. Needed for an explicit submodule, whose declarations the synthesis
    /// of the whole module leaves out (`exit(_:)`, task 0222; BG §3.2). nil: the whole module.
    public var submodule: String?

    public init(module: String, source: InterfaceSource, submodule: String? = nil) {
        self.module = module
        self.source = source
        self.submodule = submodule
    }
}

/// The parsed `bibliotek/config.yaml`.
public struct BibliotekConfig: Hashable, Sendable {
    /// Groups in file order. The generated modules, the manifest and the umbrella keep it.
    public var groups: [WrapperGroup]
    /// Where each module's interface comes from, in file order.
    public var interfaces: [InterfaceLocation]
    /// The Yiddish name of the umbrella module, a Yiddish-only lexicon word (`ביבליאָטעק`).
    public var umbrella: String
    /// The macOS deployment target (`"27.0"`): availability is judged against it (BG §7.2).
    public var deploymentTarget: String
    /// The task file id (`"0051"`) that tracks each fallback class.
    public var fallbackTasks: [FallbackClass: String]
    /// `typeImports:` in file order (BG §4, D-0123); empty when the key is absent.
    public var typeImports: [TypeImport]

    public init(
        groups: [WrapperGroup], interfaces: [InterfaceLocation], umbrella: String, deploymentTarget: String,
        fallbackTasks: [FallbackClass: String], typeImports: [TypeImport] = []
    ) {
        self.groups = groups
        self.interfaces = interfaces
        self.umbrella = umbrella
        self.deploymentTarget = deploymentTarget
        self.fallbackTasks = fallbackTasks
        self.typeImports = typeImports
    }

    /// The group whose `modules` contain `module`, or nil.
    public func group(ofModule module: String) -> WrapperGroup? {
        groups.first { group in group.modules.contains { BibliotekRules.sameScalars($0, module) } }
    }

    /// Loads and validates `bibliotek/config.yaml` (BG §4). Throws the first problem: file-level
    /// keys, then groups, interfaces, umbrella and fallback tasks in document order, then
    /// ``BibliotekError/moduleInTwoGroups(module:first:second:)`` and
    /// ``BibliotekError/unknownReexport(group:reexport:)``.
    public static func load(_ source: SourceText) throws(BibliotekError) -> BibliotekConfig {
        try BibliotekConfigLoader.load(source)
    }
}

/// One symbol the generator is asked to wrap: a declaration signature in a namespace, written
/// as the dictionaries write them (BG §5). All overloads with this signature are wrapped.
public struct SelectedSymbol: Hashable, Sendable {
    public var namespace: Namespace
    public var english: Signature
    public var location: SourceLocation
    /// The item's sense choices (BG §5.1): lexicon lookup key (`set`, `URL`) → sense tag
    /// (`collection`). Empty when the item has no `senses` key.
    public var senses: [String: String]

    public init(namespace: Namespace, english: Signature, location: SourceLocation, senses: [String: String] = [:]) {
        self.namespace = namespace
        self.english = english
        self.location = location
        self.senses = senses
    }
}

/// The parsed `bibliotek/selection.yaml` (BG §5).
public enum BibliotekSelection {
    /// Loads the selection. Each item's location is its `-` line. An item has the keys
    /// `namespace` and `english` and may have `senses` (a mapping of lookup keys to sense tags,
    /// BG §5.1); any other key is ``BibliotekError/unknownKey(_:key:)``. Throws the first problem
    /// in document order, then ``BibliotekError/selectedTwice(namespace:english:first:second:)``.
    /// Whether a chosen sense exists is checked by the generator, which has the lexicon.
    public static func load(_ source: SourceText) throws(BibliotekError) -> [SelectedSymbol] {
        try BibliotekConfigLoader.loadSelection(source)
    }
}

/// One module's interface text as read: `module` is the Swift module the text declares
/// (`SwiftUICore`); `source.file` is the label used in errors and in the manifest's `inputs`.
public struct InterfaceText: Hashable, Sendable {
    public var module: String
    public var source: SourceText

    public init(module: String, source: SourceText) {
        self.module = module
        self.source = source
    }
}
