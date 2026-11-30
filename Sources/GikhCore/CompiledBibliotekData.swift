// Dictionaries 2 and 5 as compiled into the gikh binary (docs/bibliotek-generator.md §8.4, §16.1),
// read from the constants of Generated/CompiledBibliotek.swift.

/// The ביבליאטעק data `gikh bridge --generate` compiled into this build.
public enum CompiledBibliotek {
    /// Dictionary 2: `bibliotek/manifest.yaml` as generated.
    public static let manifest: BibliotekManifest = {
        do {
            return try BibliotekManifest.load(
                SourceText(text: compiledBibliotekManifestText + "\n", file: "bibliotek/manifest.yaml"))
        } catch {
            fatalError("the compiled ביבליאטעק manifest does not load: \(error)")
        }
    }()

    /// Dictionary 5: `bibliotek/macros-and-selectors.yaml`.
    public static let macrosAndSelectors: [MacroSelectorDictionary.Entry] = {
        do {
            return try MacroSelectorDictionary.load(
                SourceText(text: compiledMacrosAndSelectorsText + "\n", file: "bibliotek/macros-and-selectors.yaml"))
        } catch {
            fatalError("the compiled dictionary 5 does not load: \(error)")
        }
    }()

    /// The requirement fallbacks of dictionary 2 (BG §16.1 item 6) as a fallback table. Kept apart
    /// from ``FallbackTable/builtIn``, which W04's locked tests fix as empty; the commands merge
    /// it in front of a project's fallback file (``FallbackTable/mergedWithBibliotek(_:)``).
    public static let fallbacks: FallbackTable = {
        do {
            return try FallbackTable(entries: manifest.requirementFallbacks)
        } catch {
            fatalError("the compiled requirement fallbacks are not a table: \(error)")
        }
    }()

    /// The variadic functions of dictionary 2 with their Yiddish names from the compiled lexicon
    /// (D-0071 item 5): the names A→B writes for them.
    public static let variadics: [DictionaryEntry] = manifest.variadicEntries(
        converter: NameConverter(lexicon: CompiledLexicon.lexicon))

    /// The B→C dictionaries with dictionaries 2 and 5 and the variadic table compiled in.
    public static func modeCDictionaries(keywords: KeywordTable, fallbacks: FallbackTable) -> ModeCDictionaries {
        ModeCDictionaries(
            keywords: keywords, fallbacks: fallbacks, bibliotek: manifest, macros: macrosAndSelectors,
            variadics: variadics)
    }
}

extension FallbackTable {
    /// The compiled requirement fallbacks (``CompiledBibliotek/fallbacks``) followed by `project`'s
    /// entries; a compiled entry that `project` restates (same kind, protocol and member) is left
    /// out, so a project may keep its own copy.
    public static func mergedWithBibliotek(_ project: FallbackTable) throws(FallbackTableError) -> FallbackTable {
        let compiled = CompiledBibliotek.fallbacks.entries.filter { entry in
            !project.entries.contains { FallbackRules.sameKey($0, entry) }
        }
        return try FallbackTable(entries: builtIn.entries + compiled + project.entries)
    }
}
