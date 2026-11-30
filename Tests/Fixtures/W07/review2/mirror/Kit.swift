public struct Box {
    public init() {}
    // (a) original disfavored, needs a Yiddish label: wrapped, with the attribute.
    @_disfavoredOverload public init<S: StringProtocol>(name: S) {}
    // The non-disfavored twin of the same signature shape: wrapped, without the attribute.
    public init(name: String, count: Int) {}
    // Original disfavored and reachable without a Yiddish label (trailing closure): not wrapped.
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, action: @escaping () -> Void) {}
    // (b) not disfavored, reachable without a Yiddish label: wrapped, with the attribute.
    public init(_ text: String, action: @escaping () -> Void) {}  // trailing closure
    public init(value: Int = 0) {}                                // a default
    public init(content: () -> Int) {}                            // trailing-closure only
    public init(_ a: Int, _ b: Int = 0, label: Int = 1) {}         // unlabelled mix, labelled defaulted
    // Not disfavored, needs a Yiddish label: wrapped, without the attribute.
    public init(count: Int) {}
    public init(_ a: Int, label: Int) {}                           // unlabelled mix, labelled required
    public init(content: () -> Int, label: Int) {}                 // a closure that is not last
    // A function-typed parameter before another one (review 15: the `>` of `->` closes no bracket).
    public init(_ f: () -> Int, value: Int = 1) {}                 // reachable as Box({ 1 }): with
    public init(transform: (Int) -> Int, value: Int) {}           // needs Yiddish labels: without
    public init(make: () -> () -> Int) {}                         // the last parameter, a function returning one: with
    public subscript(slot i: Int) -> Int { i }                     // labelled subscript
    public subscript(_ i: Int, value d: Int = 0) -> Int { i + d }  // reachable as box[1]: with
    // Functions and properties have a Yiddish base name: without, unless the original is disfavored.
    public func make(value: Int) -> Int { value }
    @_disfavoredOverload public func make(text: String) -> Int { 0 }
    public var size: Int { 0 }
    @_disfavoredOverload public var label: Int { 0 }
    public static func make(count: Int) -> Box { Box() }
}
@propertyWrapper public struct Wrap {
    public var wrappedValue: Int
    // `wrappedValue` stays English in the wrapper (BG §7.1): reachable as Wrap(wrappedValue: 1): with.
    public init(wrappedValue: Int, scale: Int = 1) { self.wrappedValue = wrappedValue }
    // Needs the Yiddish label for `scale`: without.
    public init(wrappedValue: Int, scale: Int, name: String) { self.wrappedValue = wrappedValue }
}
public enum Side { case leading, custom(Int) }
public typealias Alias = Box
public func make(value: Int) -> Int { value }
