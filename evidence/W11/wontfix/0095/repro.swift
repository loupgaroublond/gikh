// Task 0095: a Yiddish `print` that forwards its variadic arguments, by a parameter pack.
func דרוקן<each T>(_ items: repeat each T, separator: String = " ", terminator: String = "\n") {
    print(repeat each items, separator: separator, terminator: terminator)
}
