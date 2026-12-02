import Foundation
import SwiftData

extension ModelContainer {
    convenience init(for schema: Schema) throws {
        try self.init(for: schema, configurations: [ModelConfiguration(isStoredInMemoryOnly: true)])
    }
}
@MainActor func o1(_ schema: Schema) throws -> ModelContainer {
    return try ModelContainer(for: schema)
}
