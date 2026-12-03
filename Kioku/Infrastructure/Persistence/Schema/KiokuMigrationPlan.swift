import SwiftData

/// Every schema version, oldest first, and how to move between them.
///
/// With a single version there is nothing to migrate yet. Each new version adds itself to
/// `schemas` and a stage to `stages`: `.lightweight` when SwiftData can infer the change (adding
/// an optional property, a property with a default, an index), `.custom` when data must be
/// transformed.
nonisolated enum KiokuMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [KiokuSchemaV1.self]
    }

    static var stages: [MigrationStage] {
        []
    }
}
