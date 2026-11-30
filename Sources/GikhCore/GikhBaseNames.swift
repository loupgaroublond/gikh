import Foundation

// Task 0016, D-0067: the base names of a target's `.gikh` files must differ, and none may be the
// reserved `_GikhImplicitImports`. The plugin writes `<base name>.swift` for every file into one
// work directory, and macOS volumes are by default insensitive to case and normalization, so
// stems are compared after canonical decomposition and case folding.
//
// This file exists byte-identical at Sources/GikhCore/GikhBaseNames.swift and
// Plugins/GikhPlugin/GikhBaseNames.swift (a plugin cannot import GikhCore); check W04.10 compares
// the two. It needs only Foundation.

public enum GikhBaseNameProblem: Hashable, Sendable, CustomStringConvertible {
    /// The paths, as given and in input order, of two or more files with one base name.
    case sameBaseName([String])
    /// A path whose stem is `_GikhImplicitImports` in some case or normalization form.
    case reservedName(String)

    /// One line naming every path and saying why.
    public var description: String {
        switch self {
        case .sameBaseName(let paths):
            return paths.joined(separator: ", ")
                + ": these .gikh files have the same base name (compared without regard to case or"
                + " normalization), so their generated .swift files would collide; rename all but one"
        case .reservedName(let path):
            return path + ": the base name " + GikhBaseNames.reservedStem
                + " (in any case) is reserved for the file gikh generates; rename the file"
        }
    }
}

public enum GikhBaseNames {
    /// The stem of the implicit-imports file the plugin generates.
    public static let reservedStem = "_GikhImplicitImports"

    /// The problems of a target whose `.gikh` files are `paths`: one `sameBaseName` per group of
    /// clashing files and one `reservedName` per file with the reserved stem (such a file is not
    /// also grouped). Ordered by the input position of each problem's first path; empty when all
    /// is well.
    public static func problems(inGikhFiles paths: [String]) -> [GikhBaseNameProblem] {
        let reserved = key(reservedStem)
        var found: [(position: Int, problem: GikhBaseNameProblem)] = []
        var groups: [[UInt32]: (first: Int, paths: [String])] = [:]
        for (position, path) in paths.enumerated() {
            let k = key(stem(of: path))
            if k == reserved {
                found.append((position, .reservedName(path)))
            } else if groups[k] != nil {
                groups[k]!.paths.append(path)
            } else {
                groups[k] = (position, [path])
            }
        }
        for group in groups.values where group.paths.count > 1 {
            found.append((group.first, .sameBaseName(group.paths)))
        }
        return found.sorted { $0.position < $1.position }.map { $0.problem }
    }

    /// The last path component without a trailing `.gikh`.
    static func stem(of path: String) -> String {
        let name = path.split(separator: "/", omittingEmptySubsequences: false).last.map(String.init) ?? path
        let suffix = Array(".gikh".unicodeScalars)
        let scalars = Array(name.unicodeScalars)
        guard scalars.count > suffix.count, Array(scalars.suffix(suffix.count)) == suffix else { return name }
        var stem = String.UnicodeScalarView()
        stem.append(contentsOf: scalars.dropLast(suffix.count))
        return String(stem)
    }

    /// The comparison key: canonical decomposition, case folding, and decomposition again (folding
    /// may produce composed characters), as scalar values.
    static func key(_ stem: String) -> [UInt32] {
        stem.decomposedStringWithCanonicalMapping
            .folding(options: .caseInsensitive, locale: nil)
            .decomposedStringWithCanonicalMapping
            .unicodeScalars.map(\.value)
    }
}
