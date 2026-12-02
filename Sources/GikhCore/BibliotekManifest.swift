// W07 skeleton: the generator's mapping manifest, bibliotek/manifest.yaml (W07.3, W07.5),
// which is also how dictionary 2 reaches B→C and A↔B.
// Specification: docs/bibliotek-generator.md (cited as BG §9).

/// One generated wrapper module.
public struct WrapperModule: Hashable, Sendable {
    /// The group's English name (`Foundation`).
    public var english: String
    /// Its Yiddish name, by the casing round trip (`״יסוד`). Also the SwiftPM target name.
    public var yiddish: String
    /// The module name the compiler sees (`_יסוד`), ``BibliotekGenerator/compiledModuleName(ofTarget:)``.
    public var compiled: String
    /// English names of the groups it re-exports.
    public var reexports: [String]
    /// The Swift language mode the wrapper module is built in: that of the framework interface it
    /// wraps (D-0061 item 1): the lowest `-language-mode`/`-swift-version` its interfaces state, 6
    /// when none states one. The manifest writes it only when it is not 6.
    public var languageMode: Int

    public init(english: String, yiddish: String, compiled: String, reexports: [String], languageMode: Int = 6) {
        self.english = english
        self.yiddish = yiddish
        self.compiled = compiled
        self.reexports = reexports
        self.languageMode = languageMode
    }
}

/// One wrapped mapping: all overloads of one English signature in one namespace (BG §9.2).
public struct ManifestEntry: Hashable, Sendable {
    public var namespace: Namespace
    public var english: Signature
    public var yiddish: Signature
    public var kind: DeclarationKind
    /// Types only: whether the typealias has generic parameters. Nil for other kinds.
    public var generic: Bool?
    /// Contexts where Mode C must still write `english` (BG §10), in ``FallbackClass`` order.
    public var fallback: [FallbackClass]
    /// Type entries of protocols only: the protocols the interface declaration inherits from, as
    /// type namespaces (`ArgumentParser.ParsableCommand`), in interface order (BG §9.2a; W09 Q9).
    /// B→C reaches a refined protocol's requirements through them. Empty otherwise.
    public var parents: [Namespace]

    public init(
        namespace: Namespace, english: Signature, yiddish: Signature, kind: DeclarationKind, generic: Bool?,
        fallback: [FallbackClass], parents: [Namespace] = []
    ) {
        self.namespace = namespace
        self.english = english
        self.yiddish = yiddish
        self.kind = kind
        self.generic = generic
        self.fallback = fallback
        self.parents = parents
    }
}

/// A selected symbol with no wrapper, and why.
public struct UnwrappedSymbol: Hashable, Sendable {
    public var namespace: Namespace
    public var english: Signature
    public var reason: UnwrappedReason
    /// The fallback class, or nil for ``UnwrappedReason/deprecated``,
    /// ``UnwrappedReason/unavailable`` and ``UnwrappedReason/noRenameNeeded``.
    public var fallback: FallbackClass?
    /// For missing or ambiguous words: the English words, in order of first appearance.
    public var words: [String]

    public init(namespace: Namespace, english: Signature, reason: UnwrappedReason, fallback: FallbackClass?, words: [String]) {
        self.namespace = namespace
        self.english = english
        self.reason = reason
        self.fallback = fallback
        self.words = words
    }
}

/// The manifest (BG §9): what the generator emitted, in emission order.
public struct BibliotekManifest: Hashable, Sendable {
    public var sdkVersion: String
    /// Labels (``SourceText/file``) of the interfaces read, in reading order.
    public var inputs: [String]
    public var modules: [WrapperModule]
    /// The umbrella module's Yiddish name; its compiled name is the same text when it has no
    /// ״ or ־.
    public var umbrella: String
    /// Task id per fallback class used in ``entries`` or ``unwrapped``, in ``FallbackClass`` order.
    public var fallbackTasks: [FallbackClass: String]
    public var entries: [ManifestEntry]
    public var unwrapped: [UnwrappedSymbol]
    /// D-0074 item 5: the compiler's types the generator was given for Clang-synthesized
    /// declarations, in the order they were applied (§7.4 order of the wrapped entries). Written
    /// only when non-empty.
    public var typeCorrections: [BibliotekTypeCorrection]
    /// Overloads of wrapped symbols that have no wrapper (task 0107, D-0084 item 3). Written only
    /// when non-empty.
    public var unwrappedOverloads: [UnwrappedOverload] = []
    /// Overloads without a wrapper that a call could confuse with a selected or wrapped one
    /// (D-0084, task 0110). Written only when non-empty.
    public var incompleteFamilies: [FamilyGap] = []
    /// Originals a module that uses them must name in its own source (D-0120, D-0122), in the
    /// order of ``entries``. Written only when non-empty, as the last section.
    public var anchors: [BibliotekAnchor] = []

    public init(
        sdkVersion: String, inputs: [String], modules: [WrapperModule], umbrella: String,
        fallbackTasks: [FallbackClass: String], entries: [ManifestEntry], unwrapped: [UnwrappedSymbol],
        typeCorrections: [BibliotekTypeCorrection] = []
    ) {
        self.typeCorrections = typeCorrections
        self.sdkVersion = sdkVersion
        self.inputs = inputs
        self.modules = modules
        self.umbrella = umbrella
        self.fallbackTasks = fallbackTasks
        self.entries = entries
        self.unwrapped = unwrapped
    }

    /// The canonical YAML text (BG §9.1): what `bibliotek/manifest.yaml` contains, byte for byte.
    public var text: String { BibliotekManifestText.render(self) }

    /// The Swift source of `Sources/GikhCore/Generated/CompiledBibliotek.swift` (BG §8.4): the
    /// manifest text and the dictionary-5 text embedded as two raw string constants, so the
    /// `gikh` binary needs no file at run time.
    public static func compiledSource(manifestText: String, macrosAndSelectorsText: String) -> String {
        BibliotekManifestText.compiledSource(manifestText: manifestText, macrosAndSelectorsText: macrosAndSelectorsText)
    }

    /// Parses a manifest written by ``text``. `load(SourceText(text: m.text, file: f)) == m`.
    public static func load(_ source: SourceText) throws(BibliotekError) -> BibliotekManifest {
        try BibliotekManifestText.load(source)
    }

    /// The fallback contexts of the wrapped entry whose Yiddish signature is `yiddish` in
    /// `namespace` (B→C, BG §16.1), or `[]` when there is none.
    public func fallbackContexts(of yiddish: Signature, in namespace: Namespace) -> [FallbackClass] {
        entries.first {
            BibliotekRules.sameScalars($0.namespace.path, namespace.path)
                && BibliotekRules.sameScalars($0.yiddish.text, yiddish.text)
        }?.fallback ?? []
    }

    /// The built-in part of W04's fallback table (docs/b-to-c.md §4.4, BG §16.1): one
    /// `FallbackEntry(kind: .requirement, …)` per entry whose `fallback` contains
    /// ``FallbackClass/requirement`` and whose English signature is not an initializer, in
    /// ``entries`` order: `protocolName` = the Yiddish of the type entry for the namespace's last
    /// component (its English name if that type is not wrapped), `englishProtocol` = the
    /// namespace path, `member` / `englishMember` = the Yiddish / English base names, `task` =
    /// ``fallbackTasks``[.requirement], `location` nil.
    public var requirementFallbacks: [FallbackEntry] {
        entries.compactMap { entry in
            guard entry.fallback.contains(.requirement), entry.english.baseName != "init" else { return nil }
            let path = entry.namespace.path
            let parts = path.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
            let parent = parts.dropLast().joined(separator: ".")
            let last = parts.last ?? path
            let protocolEntry = entries.first {
                $0.kind == .type && BibliotekRules.sameScalars($0.namespace.path, parent)
                    && BibliotekRules.sameScalars($0.english.text, last)
            }
            return FallbackEntry(
                kind: .requirement, protocolName: protocolEntry?.yiddish.text ?? last, englishProtocol: path,
                member: entry.yiddish.baseName, englishMember: entry.english.baseName,
                task: fallbackTasks[.requirement] ?? "", location: nil)
        }
    }

    /// Dictionary 2 as data (BG §9.3): first one entry per module in namespace
    /// ``BibliotekDictionary/moduleNamespace`` (english = group name, yiddish = Yiddish module
    /// name, both plain), then one per ``entries`` item, all with `dictionary: .bibliotek` and
    /// `location: nil`, in that order.
    public var dictionaryEntries: [DictionaryEntry] {
        modules.map {
            DictionaryEntry(
                dictionary: .bibliotek, namespace: BibliotekDictionary.moduleNamespace,
                english: Signature(baseName: $0.english, argumentLabels: nil),
                yiddish: Signature(baseName: $0.yiddish, argumentLabels: nil), location: nil)
        }
            + entries.map {
                DictionaryEntry(
                    dictionary: .bibliotek, namespace: $0.namespace, english: $0.english, yiddish: $0.yiddish,
                    location: nil)
            }
    }

    /// The variadic table for B→C (D-0071 item 5, task 0095; D-0111 item 3, task 0140), all
    /// `.bibliotek` entries with the namespace and English signature as recorded:
    /// 1. one per ``unwrapped`` item with reason ``UnwrappedReason/variadic``, in manifest order;
    /// 2. one per distinct (namespace, English signature) of the ``unwrappedOverloads`` items with gap
    ///    ``OverloadGap/variadic``, in manifest order;
    /// 3. one per ``incompleteFamilies`` item with that gap whose signature is not yet listed.
    ///
    /// The Yiddish signature is that of the wrapped entry of the same namespace and English
    /// signature when there is one (the labels A→B wrote); otherwise the base name and each label
    /// go through `converter.toYiddish` (`_` stays `_`; an initializer's base name is empty, as in
    /// the manifest), and an item any of whose names has a conversion issue is left out.
    public func variadicEntries(converter: NameConverter) -> [DictionaryEntry] {
        func yiddish(_ english: String) -> String? {
            let conversion = converter.toYiddish(english)
            return conversion.issues.isEmpty ? conversion.text : nil
        }
        func converted(_ signature: Signature) -> Signature? {
            let isInitializer = signature.baseName == "init"
            guard let base = isInitializer ? "" : yiddish(signature.baseName) else { return nil }
            var labels: [String]?
            if let english = signature.argumentLabels {
                var words: [String] = []
                for label in english {
                    guard let word = label == "_" ? label : yiddish(label) else { return nil }
                    words.append(word)
                }
                labels = words
            }
            return Signature(baseName: base, argumentLabels: labels)
        }
        var result: [DictionaryEntry] = []
        var listed: Set<String> = []
        func add(_ namespace: Namespace, _ english: Signature, wrappedFirst: Bool) {
            let key = namespace.path + " " + english.text
            guard !listed.contains(key) else { return }
            let wrapped = wrappedFirst
                ? entries.first(where: { $0.namespace == namespace && $0.english == english })?.yiddish : nil
            guard let signature = wrapped ?? converted(english) else { return }
            listed.insert(key)
            result.append(DictionaryEntry(
                dictionary: .bibliotek, namespace: namespace, english: english, yiddish: signature, location: nil))
        }
        for item in unwrapped where item.reason == .variadic {
            guard let signature = converted(item.english) else { continue }
            result.append(DictionaryEntry(
                dictionary: .bibliotek, namespace: item.namespace, english: item.english, yiddish: signature,
                location: nil))
        }
        for item in unwrappedOverloads where item.gap == .variadic {
            add(item.namespace, item.english, wrappedFirst: true)
        }
        for item in incompleteFamilies where item.gap == .variadic {
            add(item.namespace, item.english, wrappedFirst: true)
        }
        return result
    }
}

/// One affected original of D-0122 item 1 and the declaration that names it (task 0146). The
/// original is emitted into its client and returns an opaque type that depends on availability,
/// so the compiler needs the opaque type's descriptor in every module that uses it and emits it
/// only in a module whose own source names the original; a call through a wrapper does not count.
public struct BibliotekAnchor: Hashable, Sendable {
    /// Every anchor is named `_gikh_anchor_<its row's index>`.
    public static let namePrefix = "_gikh_anchor_"

    /// The English name of the group whose wrapper module wraps the original (``WrapperModule/english``).
    public var group: String
    public var namespace: Namespace
    public var english: Signature
    /// The anchor's Swift text, line by line: an internal function that forwards to the original.
    public var declaration: [String]

    public init(group: String, namespace: Namespace, english: Signature, declaration: [String]) {
        self.group = group
        self.namespace = namespace
        self.english = english
        self.declaration = declaration
    }
}
