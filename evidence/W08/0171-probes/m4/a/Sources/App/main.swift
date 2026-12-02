import Foundation
import SwiftData
import Lib

enum Plan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [] }
    static var stages: [MigrationStage] { [] }
}
let s = Schema([])
let c = [ModelConfiguration(schema: s, isStoredInMemoryOnly: true)]
Swift.print(1)
_ = try? ModelContainer(for: s, migrationPlan: Plan.self, configurations: c)
Swift.print(2)
_ = try? ModelContainer.init(for: s, migrationPlan: Plan.self, configurations: c)
Swift.print(3)
let k: ModelContainer? = try? .init(for: s, migrationPlan: Plan.self, configurations: c)
Swift.print("done")
