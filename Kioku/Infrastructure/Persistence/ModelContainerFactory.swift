import Foundation
import SwiftData

enum ModelContainerFactory {
    /// Opens the store with the current schema version, migrating older stores through
    /// `KiokuMigrationPlan`. `url` is for tests that open a specific store file.
    static func make(isStoredInMemoryOnly: Bool = false, url: URL? = nil) throws -> ModelContainer {
        let schema = Schema(versionedSchema: CurrentSchema.self)
        let configuration = if let url {
            ModelConfiguration(schema: schema, url: url)
        } else {
            ModelConfiguration(schema: schema, isStoredInMemoryOnly: isStoredInMemoryOnly)
        }

        return try ModelContainer(
            for: schema,
            migrationPlan: KiokuMigrationPlan.self,
            configurations: [configuration]
        )
    }
}
