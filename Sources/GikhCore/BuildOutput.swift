/// The Mode C text handed to the Swift compiler for one `.gikh` file.
///
/// W01 spike: the `.gikh` file already held Mode C, so the only change was a leading
/// `#sourceLocation` directive. Since W04 the build tools run ``BToC/transpile(_:gikhPath:dictionaries:)``
/// instead; this stays for callers of the W01 API.
public enum BuildOutput {
    /// Returns `source` prefixed with ``BToC/sourceLocationDirective(gikhPath:)``.
    /// `gikhPath` should be absolute so that diagnostics name the real file.
    public static func modeC(source: String, gikhPath: String) -> String {
        BToC.sourceLocationDirective(gikhPath: gikhPath) + source
    }
}
