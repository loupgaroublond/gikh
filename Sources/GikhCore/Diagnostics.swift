// W04 skeleton: compiler diagnostics rewritten to point at the `.gikh` file, with Yiddish names
// (design doc, "Diagnostics and the source map"). Specification: docs/b-to-c.md ("Diagnostics").

/// Rewrites compiler output for builds that run through `gikh` (`gikh compile`).
public struct DiagnosticRewriter: Sendable {

    /// `sourceMaps`: one per Mode C file of the build; a diagnostic is rewritten when its path is
    /// exactly one map's ``SourceMap/gikhPath``. `keywords`: dictionary 1, for English keyword
    /// spellings quoted in messages.
    public init(sourceMaps: [SourceMap], keywords: KeywordTable) {
        fatalError("unimplemented: W04")
    }

    /// One line of compiler output, without its line end. A diagnostic line
    /// `<gikhPath>:<line>:<column>: <severity>: <message>` (severity `error`, `warning`, `note` or
    /// `remark`) comes back with the `.gikh` column and with quoted English names replaced by their
    /// Yiddish names; every other line comes back unchanged.
    public func rewrite(line: String) -> String {
        fatalError("unimplemented: W04")
    }

    /// Every line of `output` through ``rewrite(line:)``. Line ends (`\n`, `\r\n`, `\r`) are kept
    /// exactly as they are.
    public func rewrite(output: String) -> String {
        fatalError("unimplemented: W04")
    }
}
