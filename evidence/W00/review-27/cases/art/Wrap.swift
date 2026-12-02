@_exported import Orig
extension V {
    @_transparent public func פּאַד() -> some V { self.pad() }
    @_transparent public func ראַם() -> some V { self.frame() }
    @_transparent public func מיט(_ f: (Self) -> Void) { self.with(f) }
    @_transparent public func אויפֿגאַבע(פֿאָרצוג priority: Prio = .high, עטיקעט label: String = "", _ f: () -> Void) -> Self { self.task(priority: priority, label: label, f) }
}
@_transparent public func לאָדן(_ name: String, אָפּציעס options: Set<Int> = []) -> Int { load(name, options: options) }
@available(macOS 14, *)
@_transparent public func איצט() -> Int { now() }
