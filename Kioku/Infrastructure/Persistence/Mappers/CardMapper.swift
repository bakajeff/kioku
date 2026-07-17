import Foundation

enum CardMapper {
    static func toDomain(_ record: CardRecord) -> Card {
        Card(
            id: record.id,
            deckID: record.deckID,
            front: record.front,
            back: record.back,
            createdAt: record.createdAt,
            updatedAt: record.updatedAt
        )
    }

    static func toRecord(_ card: Card) -> CardRecord {
        CardRecord(
            id: card.id,
            deckID: card.deckID,
            front: card.front,
            back: card.back,
            createdAt: card.createdAt,
            updatedAt: card.updatedAt
        )
    }

    static func update(_ record: CardRecord, with card: Card) {
        record.id = card.id
        record.deckID = card.deckID
        record.front = card.front
        record.back = card.back
        record.createdAt = card.createdAt
        record.updatedAt = card.updatedAt
    }
}
