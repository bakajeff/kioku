import SwiftData

/// Adds the formatting of a card's front and back, stored next to their plain text. Its models
/// live in `Models/`, nested in this enum.
///
/// Never change these models once a version has shipped; see `KiokuSchemaV1`.
nonisolated enum KiokuSchemaV2: VersionedSchema {
    static let versionIdentifier = Schema.Version(2, 0, 0)

    static var models: [any PersistentModel.Type] {
        [DeckRecord.self, CardRecord.self, ReviewRecord.self]
    }
}
