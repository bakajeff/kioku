import Foundation
import SwiftData

final class SwiftDataCardRepository: CardRepository, @unchecked Sendable {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func save(_ card: Card) async throws {
        try modelContext.upsert(card)
        try modelContext.save()
    }

    func card(id: UUID) async throws -> Card? {
        try modelContext.cardRecord(id: id).map(CardMapper.toDomain)
    }

    func allCards() async throws -> [Card] {
        try modelContext.fetch(FetchDescriptor<CardRecord>()).map(CardMapper.toDomain)
    }

    func cards(deckID: UUID) async throws -> [Card] {
        try modelContext.cardRecords(deckID: deckID).map(CardMapper.toDomain)
    }

    /// Runs a `COUNT` in SQLite, so no card is turned into an object.
    func countCards(deckID: UUID, dueBy date: Date?) async throws -> Int {
        guard let date else {
            return try modelContext.fetchCount(FetchDescriptor(
                predicate: #Predicate<CardRecord> { $0.deckID == deckID }
            ))
        }

        return try modelContext.fetchCount(FetchDescriptor(
            predicate: #Predicate<CardRecord> { $0.deckID == deckID && $0.dueDate <= date }
        ))
    }

    func delete(id: UUID) async throws {
        guard let record = try modelContext.cardRecord(id: id) else {
            return
        }

        try modelContext.reviewRecords(cardID: id).forEach(modelContext.delete)
        modelContext.delete(record)
        try modelContext.save()
    }
}
