/// The schema version the app reads and writes. The rest of the app uses these names, so moving to
/// a new version only means changing this file.
typealias CurrentSchema = KiokuSchemaV2

typealias DeckRecord = CurrentSchema.DeckRecord
typealias CardRecord = CurrentSchema.CardRecord
typealias ReviewRecord = CurrentSchema.ReviewRecord
