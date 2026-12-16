@_exported import SwiftUI
@_exported import SwiftData
@_exported import Observation
@_exported import Foundation
public typealias ״צושטאַנד<V> = SwiftUI.State<V>
public typealias ״באַאָבאַכטבאַר = Observation.Observable
public typealias ״פּרעדיקאַט<each I> = Foundation.Predicate<repeat each I>
public typealias ״אָנפֿרעג<E, R> = SwiftData.Query<E, R> where E: PersistentModel, R: Sendable
@attached(accessor, names: named(init), named(get), named(set)) @attached(peer, names: prefixed(`_`), prefixed(__), prefixed(`$`)) public macro ״צושטאַנד() = #externalMacro(module: "SwiftUIMacros", type: "StateMacro")
@attached(member, names: named(_$observationRegistrar), named(access), named(withMutation), named(shouldNotifyObservers)) @attached(memberAttribute) @attached(extension, conformances: Observable) public macro ״באַאָבאַכטבאַר() = #externalMacro(module: "ObservationMacros", type: "ObservableMacro")
@freestanding(expression) public macro ״פּרעדיקאַט<each Input>(_ body: (repeat each Input) -> Bool) -> Foundation.Predicate<repeat each Input> = #externalMacro(module: "FoundationMacros", type: "PredicateMacro")
@attached(member, conformances: Observable, PersistentModel, Sendable, names: named(_$backingData), named(persistentBackingData), named(schemaMetadata), named(init), named(_$observationRegistrar), named(_SwiftDataNoType), named(access), named(withMutation)) @attached(memberAttribute) @attached(extension, conformances: Observable, PersistentModel, Sendable) public macro ״מאָדעל() = #externalMacro(module: "SwiftDataMacros", type: "PersistentModelMacro")
@attached(accessor) @attached(peer, names: prefixed(`_`)) public macro ״אָנפֿרעג() = #externalMacro(module: "SwiftDataMacros", type: "QueryMacro")
@attached(accessor) @attached(peer, names: prefixed(`_`)) public macro ״אָנפֿרעג<Value, Element>(filter: Predicate<Element>? = nil, סאָרטירן keyPath: KeyPath<Element, Value>, order: SortOrder = .forward, transaction: Transaction? = nil) = #externalMacro(module: "SwiftDataMacros", type: "QueryMacro") where Value : Comparable, Element : PersistentModel
