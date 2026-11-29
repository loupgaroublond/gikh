public struct Box {
    var storage: [Int] = [0, 0, 0]
    public init() {}
    public var plain: Int = 0
    public var computed: Int { get { storage[0] } set { storage[0] = newValue } }
    public var modified: Int { get { storage[1] } _modify { yield &storage[1] } }
    public var readOnly: Int { storage[2] }
    public subscript(slot i: Int) -> Int { get { storage[i] } set { storage[i] = newValue } }
    public subscript(item i: Int) -> Int { get { storage[i] } _modify { yield &storage[i] } }
    public subscript(value i: Int) -> Int { storage[i] }
}
public struct Pointer {
    let base: UnsafeMutablePointer<Int>
    public init(_ base: UnsafeMutablePointer<Int>) { self.base = base }
    public var pointee: Int {
        unsafeAddress { UnsafePointer(base) }
        nonmutating unsafeMutableAddress { base }
    }
    public subscript(at i: Int) -> Int {
        unsafeAddress { UnsafePointer(base + i) }
        nonmutating unsafeMutableAddress { base + i }
    }
}
