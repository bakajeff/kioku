import Foundation

nonisolated enum DeckMapper {
    static func toDomain(_ record: DeckRecord) -> Deck {
        Deck(
            id: record.id,
            name: record.name,
            speechLanguage: SpeechLanguage(rawValue: record.speechLanguageCode) ?? .defaultLanguage,
            createdAt: record.createdAt,
            updatedAt: record.updatedAt,
            isArchived: record.isArchived
        )
    }

    static func toRecord(_ deck: Deck) -> DeckRecord {
        let record = DeckRecord()
        update(record, with: deck)
        return record
    }

    static func update(_ record: DeckRecord, with deck: Deck) {
        record.id = deck.id
        record.name = deck.name
        record.speechLanguageCode = deck.speechLanguage.rawValue
        record.createdAt = deck.createdAt
        record.updatedAt = deck.updatedAt
        record.isArchived = deck.isArchived
    }
}
