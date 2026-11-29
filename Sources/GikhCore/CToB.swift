// W05 skeleton: C→B, Mode C (as B→C wrote it, with its source map) back to Mode B in fmt form.
// Specification: docs/fmt-and-verify.md ("C→B and the round trip"). Tests: docs/w05-test-plan.md.

public enum CToBError: Error, Hashable, Sendable {
    /// The first line is not `BToC.sourceLocationDirective(gikhPath: sourceMap.gikhPath)`.
    case headerMismatch
    /// `SlashFlip.toModeB` refused the body.
    case slashes(ModeBError)
    /// A `module` or `fallback` entry whose position holds no Mode C token with its `swiftText`,
    /// or that no token used.
    case sourceMapMismatch(SourceMapEntry)
}

public enum CToB {

    /// Mode C → Mode B (docs/fmt-and-verify.md §5.3):
    ///
    /// 1. drop the header line (it must match the map's `gikhPath`);
    /// 2. `SlashFlip.toModeB` on the rest;
    /// 3. with swift-syntax (internally): a token at the position of a `module` or `fallback` map
    ///    entry is written as its `gikhText`; a keyword token whose text is a row's `english` as
    ///    that row's `yiddish`; an identifier `Type`/`Protocol` that is a member access's name as
    ///    the table's Yiddish for it; every other token as it is. No other map entry is read;
    /// 4. `ModeBFormatter.format(_, spellings: .none)`.
    ///
    /// For every build-form text `y` that B→C accepts, `transpile` of B→C's output gives `y` byte
    /// for byte.
    public static func transpile(
        _ modeC: String, sourceMap: SourceMap, keywords: KeywordTable
    ) throws(CToBError) -> String {
        fatalError("unimplemented: W05")
    }
}
