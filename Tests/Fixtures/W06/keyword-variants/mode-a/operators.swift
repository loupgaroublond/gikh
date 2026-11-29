struct Point: Equatable {
    var x: Int

    static func == (left: Point, right: Point) -> Bool {
        left.x == right.x
    }

    static func + (left: Point, right: Point) -> Point {
        Point(x: left.x + right.x)
    }

    static prefix func - (point: Point) -> Point {
        Point(x: -point.x)
    }
}

let café = 1

func load(from start: Int) -> Int {
    start
}
