import Foundation
import SwiftData

/// The fetches and saves the repositories and the review transaction share, so each query is
/// written once.
nonisolated extension ModelContext {
    func first<Model: PersistentModel>(where predicate: Predicate<Model>) throws -> Model? {
        var descriptor = FetchDescriptor<Model>(predicate: predicate)
        descriptor.fetchLimit = 1
        return try fetch(descriptor).first
    }

    func deckRecord(id: UUID) throws -> DeckRecord? {
        try first(where: #Predicate<DeckRecord> { $0.id == id })
    }

    func cardRecord(id: UUID) throws -> CardRecord? {
        try first(where: #Predicate<CardRecord> { $0.id == id })
    }

    func reviewRecord(id: UUID) throws -> ReviewRecord? {
        try first(where: #Predicate<ReviewRecord> { $0.id == id })
    }

    func cardRecords(deckID: UUID) throws -> [CardRecord] {
        try fetch(FetchDescriptor(predicate: #Predicate<CardRecord> { $0.deckID == deckID }))
    }

    func reviewRecords(cardIDs: Set<UUID>) throws -> [ReviewRecord] {
        guard !cardIDs.isEmpty else {
            return []
        }
        return try fetch(FetchDescriptor(predicate: #Predicate<ReviewRecord> { cardIDs.contains($0.cardID) }))
    }

    func reviewRecords(cardID: UUID) throws -> [ReviewRecord] {
        try fetch(FetchDescriptor(predicate: #Predicate<ReviewRecord> { $0.cardID == cardID }))
    }

    /// Updates the deck's record, or inserts one when the deck is new. Does not save.
    func upsert(_ deck: Deck) throws {
        if let record = try deckRecord(id: deck.id) {
            DeckMapper.update(record, with: deck)
        } else {
            insert(DeckMapper.toRecord(deck))
        }
    }

    /// Updates the card's record, or inserts one when the card is new. Does not save.
    func upsert(_ card: Card) throws {
        if let record = try cardRecord(id: card.id) {
            CardMapper.update(record, with: card)
        } else {
            insert(CardMapper.toRecord(card))
        }
    }

    /// Updates the review's record, or inserts one when the review is new. Does not save.
    func upsert(_ review: Review) throws {
        if let record = try reviewRecord(id: review.id) {
            ReviewMapper.update(record, with: review)
        } else {
            insert(ReviewMapper.toRecord(review))
        }
    }
}
