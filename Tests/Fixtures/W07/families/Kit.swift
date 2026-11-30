// Task 0110 fixture (D-0065): overload families. Kit.swiftinterface beside it is what swiftc 6.4.2 emits for this
// file (swiftc -emit-module-interface -enable-library-evolution -module-name Kit -swift-version 6). Every case is
// numbered; Tests/GikhCoreTests/W07_11_Families.swift cites the numbers. A "call shape" is the labels a call
// writes in parentheses plus its trailing closures; `cover(_:)` is the shape of `x.cover(y)`.
public protocol Style {}
public struct Paint: Style, Shown { public init() {} }  // both, like SwiftUI's Color (a View and a ShapeStyle)
public protocol Shown {}
public struct Card: Shown { public init() {} }

extension Shown {
    // (1) The reviewer's H1 case: the selected overload is disfavored, its unselected sibling is not, and both take
    //     the call `cover(_:)`. English `card.cover(Paint())` takes cover(_:edges:); a Yiddish call must too.
    @_disfavoredOverload public func cover<V: Shown>(_ view: V, align: Int = 0) -> Int { 1 }
    public func cover<S: Style>(_ style: S, edges: Int = 0) -> Int { 2 }
    // (2) Needs its own label `in:`: no call shape in common with (1); never added.
    public func cover<S: Style>(_ style: S, in frame: Int) -> Int { 3 }
    // (3) Trailing closures: both take `show {}` and `show(content:)`.
    public func show(content: () -> Int) -> Int { 4 }
    public func show(align: Int = 0, content: () -> Int) -> Int { 5 }
    // (4) A sibling whose label `zoom` has no lexicon word: both take `tint(_:)`.
    public func tint(_ value: Int) -> Int { 6 }
    public func tint(_ value: Int, zoom: Int = 0) -> Int { 7 }
    // (5) A deprecated sibling: both take `pad()`.
    public func pad(size: Int = 0) -> Int { 8 }
    @available(*, deprecated, message: "use pad(size:)")
    public func pad() -> Int { 9 }
    // (6) A variadic sibling: both take `pick(_:label:)` and `pick(_:)`.
    public func pick(_ items: [Int], label: Int = 0) -> Int { 10 }
    public func pick(_ items: Int..., label: Int = 0) -> Int { 11 }
    // (7) Members that share a base name but no call shape: `mark(_:)` and `mark(at:)`. Never added.
    public func mark(_ value: Int) -> Int { 12 }
    public func mark(at value: Int) -> Int { 13 }
}

public struct Panel {
    // (8) Initializers keep the English base name: the label-free call `Panel(1)` reaches the originals as in
    //     English, so it joins nothing. The labelled call `Panel(1, align: 2)` reaches only wrappers:
    //     init(_:align:) and init(_:align:edges:) share it; init(_:) and init(_:spacing:) share only `Panel(1)`.
    public init(_ value: Int) {}
    public init(_ value: Int, align: Int = 0) {}
    public init(_ value: Int, align: Int, edges: Int = 0) {}
    public init(_ value: Int, spacing: Int = 0) {}
    // (9) The D-0061 class (task 0107): a disfavored original that a call can reach without a Yiddish label is
    //     never wrapped; its sibling of the same signature is. Both take `Panel(t, action:)`.
    public init(_ title: String, action: @escaping () -> Void) {}
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, action: @escaping () -> Void) {}
    // (10) Static and instance members of one name are separate: `p.make()` and `Panel.make()` are different calls.
    public func make(count: Int = 0) -> Int { count }
    public static func make(count: Int = 0, size: Int = 0) -> Panel { Panel(count) }
    // (11) Subscripts: `p[1, slot: 2]` is common to both.
    public subscript(_ i: Int, slot s: Int) -> Int { i + s }
    public subscript(_ i: Int, slot s: Int, size z: Int = 0) -> Int { i + s + z }
}

// (12) A requirement and its default implementation are one member, not two; `run(count:label:)` shares
//      `run(count:)` with the requirement.
public protocol Runner {
    func run(count: Int)
}
extension Runner {
    public func run(count: Int) {}
    public func run(count: Int, label: Int = 0) {}
}

// (13) A sibling found through completion that itself has a sibling: `step(_:)` (selected) shares `step(_:)` with
//      step(_:by:) (added), which shares `step(_:by:)` with step(_:by:limit:) (added in turn).
public func step(_ value: Int) -> Int { value }
public func step(_ value: Int, by: Int = 1) -> Int { value + by }
public func step(_ value: Int, by: Int, limit: Int = 0) -> Int { value + by + limit }

// (14) H2 (D-0074 item 4): an `@autoclosure` last parameter is not a trailing closure. hold(_:then:) (selected)
//      takes `card.hold(1) { 2 }`; hold(_:otherwise:) cannot (a closure literal is no autoclosure), so the two
//      share no call shape and hold(_:otherwise:) is not added.
extension Shown {
    public func hold(_ value: Int, then: () -> Int) -> Int { value }
    public func hold(_ value: Int, otherwise: @autoclosure () -> Int) -> Int { value }
}

// (15) H2 with D-0061: a disfavored original whose last parameter is an autoclosure needs its Yiddish label, so it is
//      wrapped beside its twin of the same signature and is no unwrapped overload.
extension Panel {
    public init(_ title: String, fallback: @autoclosure () -> Int) {}
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, fallback: @autoclosure () -> Int) {}
}
