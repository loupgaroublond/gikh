struct Reading {
    var value: Double
}

func useOtherFile(readings: [Reading], values: [Double], word: String) -> Double {
    let mean = readings.average(of: \.value)
    let middle = readings.middle
    let blank = [Reading].blank
    let pair = Array.pair(1.5, 2.5)
    let wrapped = values[wrapping: 7]
    let twice = Array(twice: 2.0)
    let total = values.total()
    let spread = values.spread
    let second = values.second()
    let long = values.isLong
    let tally = readings.tally(of: \.value)
    let ownPrefix = word.hasPrefix(3)
    let ownFirst = word.first
    let frameworkPrefix = word.hasPrefix("a")
    let frameworkLast = values.last
    let frameworkSorted = values.sorted()
    let frameworkInit = Array(repeating: 1.0, count: 2)
    let frameworkContains = values.contains(2.0)
    let empty = Array<Double>.blank
    let frameworkStatic = Double.pi
    _ = (middle, blank, pair, twice, second, long, ownPrefix, ownFirst, frameworkPrefix, frameworkLast)
    _ = (frameworkSorted, frameworkInit, frameworkContains, empty, frameworkStatic)
    return mean + wrapped + total + spread + tally
}
