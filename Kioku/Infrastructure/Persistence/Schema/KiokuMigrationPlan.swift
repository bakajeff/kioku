import SwiftData

/// Every schema version, oldest first, and how to move between them.
///
/// Each new version adds itself to `schemas` and a stage to `stages`: `.lightweight` when
/// SwiftData can infer the change (adding an optional property, a property with a default, an
/// index), `.custom` when data must be transformed.
nonisolated enum KiokuMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [KiokuSchemaV1.self, KiokuSchemaV2.self]
    }

    static var stages: [MigrationStage] {
        [migrateV1toV2]
    }

    /// V2 only adds the optional `frontRuns` and `backRuns`, so existing cards keep their plain
    /// text and simply have no formatting.
    static let migrateV1toV2 = MigrationStage.lightweight(
        fromVersion: KiokuSchemaV1.self,
        toVersion: KiokuSchemaV2.self
    )
}
