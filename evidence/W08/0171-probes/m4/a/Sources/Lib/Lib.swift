import Foundation
import SwiftData

extension ModelContainer {
    public convenience init(for schema: Schema, migrationPlan: any SchemaMigrationPlan.Type, configurations: [ModelConfiguration]) throws {
        Swift.print("own")
        try self.init(for: schema, migrationPlan: Optional.some(migrationPlan), configurations: configurations)
    }
}
