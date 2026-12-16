@_transparent public func דרוקן<each T>(_ items: repeat each T, separator: String = " ", terminator: String = "\n") {
    print(repeat each items, separator: separator, terminator: terminator)
}
דרוקן(1, "a", [2, 3], separator: ",")
דרוקן()
print(1, "a", [2, 3], separator: ",")
let o: Int? = 5
דרוקן(o as Any, 2.5)
print(o as Any, 2.5)
דרוקן(o)
print(o as Any)
