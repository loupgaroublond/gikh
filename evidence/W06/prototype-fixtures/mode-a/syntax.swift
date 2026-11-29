import Foundation

// A comment with / and \ and English words.
/* block / comment */

@Model
final class Shape<Content> {
    private(set) var width = 0x1F
    var height = 1_000
    var `default`: Int = 0
    var get = 1

    init(width: Int) {
        self.width = width
    }

    var area: Int { width * height / 2 }

    func scaled(by scale: Int) -> Self {
        let half = width / 2
        print("half: \(half), scale: \(scale)" + #"/\(x)"#)
        return self
    }
}

let widths = [Shape<Int>(width: 2)].map(\.width)
let total = widths.reduce(0) { $0 + $1 }
let pattern = #/[a-z]+\/x/#
let text = """
    multi / line \(total)
    """

#if DEBUG
let value = 1
#endif
