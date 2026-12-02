import Foundation
import SwiftData

typealias MC = ModelContainer
@MainActor func c01(_ schema: Schema, _ configuration: ModelConfiguration) throws -> ModelContainer {
    return try ModelContainer(for: schema, configurations: configuration)
}
@MainActor func c02(_ schema: Schema, _ configuration: ModelConfiguration) throws -> ModelContainer {
    return try ModelContainer.init(for: schema, configurations: configuration)
}
@MainActor func c03(_ schema: Schema, _ configuration: ModelConfiguration) throws -> ModelContainer {
    return try SwiftData.ModelContainer(for: schema, configurations: configuration)
}
@MainActor func c04(_ schema: Schema, _ configuration: ModelConfiguration) throws -> ModelContainer {
    return try .init(for: schema, configurations: configuration)
}
@MainActor func c05(_ schema: Schema) throws -> ModelContainer {
    return try ModelContainer(for: schema)
}
@MainActor func c06(_ t: any PersistentModel.Type, _ u: any PersistentModel.Type) throws -> ModelContainer {
    return try ModelContainer(for: t, u)
}
@MainActor func c07(_ t: any PersistentModel.Type, _ configuration: ModelConfiguration) throws -> ModelContainer {
    return try ModelContainer(for: t, configurations: configuration, configuration)
}
@MainActor func c08(_ schema: Schema, _ configuration: ModelConfiguration) throws -> ModelContainer {
    return try MC(for: schema, configurations: configuration)
}
@MainActor func c09(_ schema: Schema, _ configuration: ModelConfiguration) throws -> ModelContainer {
    return try ModelContainer(for: schema, migrationPlan: nil, configurations: configuration)
}
@MainActor func c10(_ t: any PersistentModel.Type, _ v: Schema.Version) -> Schema {
    return Schema(t, t, version: v)
}
@MainActor func c11(_ t: any PersistentModel.Type) -> ModelConfiguration {
    return ModelConfiguration(for: t, isStoredInMemoryOnly: true)
}
@MainActor func c12(_ schema: Schema, _ configuration: ModelConfiguration) throws -> ModelContainer? {
    return try Optional<ModelContainer>.some(ModelContainer(for: schema, configurations: [configuration]))
}
@MainActor func c13(_ schema: Schema, _ configuration: ModelConfiguration) throws -> [ModelContainer] {
    return try [schema].map { try ModelContainer(for: $0, configurations: configuration) }
}
@MainActor func c14(_ schema: Schema, _ configuration: ModelConfiguration) throws -> ModelContainer {
    let make = ModelContainer.init(for:migrationPlan:configurations:) as (Schema, (any SchemaMigrationPlan.Type)?, [ModelConfiguration]) throws -> ModelContainer
    return try make(schema, nil, [configuration])
}
