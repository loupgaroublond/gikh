import Foundation

// Task 0016, D-0067. Declarations only: the tests were written and locked before the fix.
// The finished file also lives, byte-identical, at Plugins/GikhPlugin/GikhBaseNames.swift.

public enum GikhBaseNameProblem: Hashable, Sendable, CustomStringConvertible {
    case sameBaseName([String])
    case reservedName(String)

    public var description: String {
        fatalError("unimplemented: task 0016")
    }
}

public enum GikhBaseNames {
    public static func problems(inGikhFiles paths: [String]) -> [GikhBaseNameProblem] {
        fatalError("unimplemented: task 0016")
    }
}
