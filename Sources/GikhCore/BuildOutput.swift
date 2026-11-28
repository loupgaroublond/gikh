/// The Mode C text handed to the Swift compiler for one `.gikh` file.
///
/// W01 spike: the `.gikh` file already holds Mode C, so the only change is a leading
/// `#sourceLocation` directive that maps every line back to the `.gikh` file. From W04 the
/// contents are the B→C translation instead.
public enum BuildOutput {
    /// Returns `source` prefixed with `#sourceLocation(file: "<gikhPath>", line: 1)`.
    /// `gikhPath` should be absolute so that diagnostics name the real file.
    public static func modeC(source: String, gikhPath: String) -> String {
        "#sourceLocation(file: \"\(escaped(gikhPath))\", line: 1)\n" + source
    }

    private static func escaped(_ path: String) -> String {
        var result = ""
        for character in path {
            switch character {
            case "\\": result += "\\\\"
            case "\"": result += "\\\""
            default: result.append(character)
            }
        }
        return result
    }
}
