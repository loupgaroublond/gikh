import Foundation
import SwiftData

@MainActor func container(_ schema: Schema, _ configuration: ModelConfiguration) throws -> ModelContainer {
    return try ModelContainer(for: schema, configurations: configuration)
}

@MainActor func containers(_ schema: Schema, _ configurations: [ModelConfiguration]) throws -> ModelContainer {
    return try ModelContainer(for: schema, configurations: configurations)
}
