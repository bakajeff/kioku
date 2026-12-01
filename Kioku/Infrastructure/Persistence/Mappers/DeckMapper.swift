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
        DeckRecord(
            id: deck.id,
            name: deck.name,
            speechLanguageCode: deck.speechLanguage.rawValue,
            createdAt: deck.createdAt,
            updatedAt: deck.updatedAt,
            isArchived: deck.isArchived
        )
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
