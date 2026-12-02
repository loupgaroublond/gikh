import SwiftUI
extension Swift::Dictionary {
    // W1: today's form
    public subscript(_ key: Key, gs defaultValue: @autoclosure () -> Value) -> Value {
        @_transparent get { self[key, default: defaultValue()] }
        @_transparent set { self[key, default: defaultValue()] = newValue }
    }
    // W2: get, set, _modify
    public subscript(_ key: Key, gsm defaultValue: @autoclosure () -> Value) -> Value {
        @_transparent get { self[key, default: defaultValue()] }
        @_transparent set { self[key, default: defaultValue()] = newValue }
        @_transparent _modify { yield &self[key, default: defaultValue()] }
    }
    // W3: get, _modify (the original's accessors)
    public subscript(_ key: Key, gm defaultValue: @autoclosure () -> Value) -> Value {
        @_transparent get { self[key, default: defaultValue()] }
        @_transparent _modify { yield &self[key, default: defaultValue()] }
    }
}
extension Swift::Array {
    public var ershter: Element? { @_transparent get { self.first } }
    public subscript(gs index: Int) -> Element {
        @_transparent get { self[index] }
        @_transparent set { self[index] = newValue }
    }
    public subscript(gsm index: Int) -> Element {
        @_transparent get { self[index] }
        @_transparent set { self[index] = newValue }
        @_transparent _modify { yield &self[index] }
    }
}
extension SwiftUICore::Binding {
    public var wertGS: Value {
        @_transparent get { self.wrappedValue }
        @_transparent nonmutating set { self.wrappedValue = newValue }
    }
    public var wertGSM: Value {
        @_transparent get { self.wrappedValue }
        @_transparent nonmutating set { self.wrappedValue = newValue }
        @_transparent nonmutating _modify { yield &self.wrappedValue }
    }
}
extension Foundation::UserDefaults {
    public static var stGSM: Bool {
        @_transparent get { Foundation.ProcessInfo.processInfo.automaticTerminationSupportEnabled }
        @_transparent set { Foundation.ProcessInfo.processInfo.automaticTerminationSupportEnabled = newValue }
        @_transparent _modify { yield &Foundation.ProcessInfo.processInfo.automaticTerminationSupportEnabled }
    }
}
