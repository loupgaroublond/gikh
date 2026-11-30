public struct Grid {
    // The SDK's attribute on an initializer over Range<Int>: unsupported (a forwarded range is not constant).
    @_semantics("swiftui.requires_constant_range")
    public init(_ data: Range<Int>, content: @escaping (Int) -> Int) {}
    // The same parameter types without the attribute: wrapped (SwiftUI has such, e.g. its slider-tick ForEach).
    public init(_ data: Range<Int>, row: @escaping (Int) -> Int) {}
    // The attribute on an initializer whose first parameter is not a Range<Int>: unsupported.
    @_semantics("swiftui.requires_constant_range")
    public init(count: Int, content: @escaping (Int) -> Int) {}
    // Another _semantics attribute: wrapped.
    @_semantics("optimize.sil.specialize.generic.never")
    public init(count: Int, row: @escaping (Int) -> Int) {}
    // The attribute on a function: unsupported.
    @_semantics("swiftui.requires_constant_range")
    public func make(_ data: Range<Int>) -> Int { 0 }
    // A function over Range<Int> without the attribute: wrapped.
    public func make(row data: Range<Int>) -> Int { 0 }
}
