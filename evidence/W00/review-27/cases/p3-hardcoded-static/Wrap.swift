@_exported import Orig
extension V { @_transparent public func אויפֿגאַבע(פֿאָרצוג priority: Prio = .high, עטיקעט label: String = "", _ f: () -> Void) -> Self { self.task(priority: .high, label: label, f).task(priority: .low, label: label, f) } }
@_transparent public func לאָדן(_ name: String, אָפּציעס options: Set<Int> = []) -> Int { load(name, options: options) }
