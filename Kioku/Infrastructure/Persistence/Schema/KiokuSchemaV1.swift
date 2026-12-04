import SwiftData

/// The schema the first release shipped with. Its models live in `Models/`, nested in this enum.
///
/// Never change these models once a version has shipped: SwiftData compares a store against the
/// exact models of its version to migrate it. To change the schema, add the next version with
/// copies of the models, point `CurrentSchema` at it, and add a stage to `KiokuMigrationPlan`.
nonisolated enum KiokuSchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)

    static var models: [any PersistentModel.Type] {
        [DeckRecord.self, CardRecord.self, ReviewRecord.self]
    }
}
