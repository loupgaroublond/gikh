// A different library of the same module name (review of task 0227): the Yiddish name `״מאָדעל` declares Observation's macro.
import Observation

@available(macOS 14.0, iOS 17.0, watchOS 10.0, tvOS 17.0, *)
@attached(member, names: named(_$observationRegistrar), named(access), named(withMutation), named(shouldNotifyObservers))
@attached(memberAttribute)
@attached(extension, conformances: Observation.Observable)
public macro ״מאָדעל() = #externalMacro(module: "ObservationMacros", type: "ObservableMacro")
