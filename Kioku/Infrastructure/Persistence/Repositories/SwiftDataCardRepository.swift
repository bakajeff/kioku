import Foundation
import SwiftData

final class SwiftDataCardRepository: CardRepository, @unchecked Sendable {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func save(_ card: Card) async throws {
        if let existingRecord = try fetchRecord(id: card.id) {
            CardMapper.update(existingRecord, with: card)
        } else {
            modelContext.insert(CardMapper.toRecord(card))
        }

        try modelContext.save()
    }

    func card(id: UUID) async throws -> Card? {
        guard let record = try fetchRecord(id: id) else {
            return nil
        }

        return try CardMapper.toDomain(record)
    }

    func allCards() async throws -> [Card] {
        let descriptor = FetchDescriptor<CardRecord>()
        let records = try modelContext.fetch(descriptor)

        return try records.map { try CardMapper.toDomain($0) }
    }

    func cards(deckID: UUID) async throws -> [Card] {
        let descriptor = FetchDescriptor<CardRecord>(
            predicate: #Predicate { record in
                record.deckID == deckID
            }
        )
        let records = try modelContext.fetch(descriptor)

        return try records.map { try CardMapper.toDomain($0) }
    }

    /// Runs a `COUNT` in SQLite, so no card is turned into an object.
    func countCards(deckID: UUID, dueBy date: Date?) async throws -> Int {
        guard let date else {
            return try modelContext.fetchCount(FetchDescriptor<CardRecord>(
                predicate: #Predicate { record in
                    record.deckID == deckID
                }
            ))
        }

        return try modelContext.fetchCount(FetchDescriptor<CardRecord>(
            predicate: #Predicate { record in
                record.deckID == deckID && record.dueDate <= date
            }
        ))
    }

    func delete(id: UUID) async throws {
        guard let record = try fetchRecord(id: id) else {
            return
        }

        let reviewRecords = try fetchReviewRecords(cardID: id)
        reviewRecords.forEach(modelContext.delete)
        modelContext.delete(record)
        try modelContext.save()
    }

    private func fetchReviewRecords(cardID: UUID) throws -> [ReviewRecord] {
        let descriptor = FetchDescriptor<ReviewRecord>(
            predicate: #Predicate { record in
                record.cardID == cardID
            }
        )

        return try modelContext.fetch(descriptor)
    }

    private func fetchRecord(id: UUID) throws -> CardRecord? {
        var descriptor = FetchDescriptor<CardRecord>(
            predicate: #Predicate { record in
                record.id == id
            }
        )
        descriptor.fetchLimit = 1

        return try modelContext.fetch(descriptor).first
    }
}
