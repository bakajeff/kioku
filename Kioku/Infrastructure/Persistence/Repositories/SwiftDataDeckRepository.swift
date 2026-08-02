import Foundation
import SwiftData

final class SwiftDataDeckRepository: DeckRepository, @unchecked Sendable {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func save(_ deck: Deck) async throws {
        if let existingRecord = try fetchRecord(id: deck.id) {
            DeckMapper.update(existingRecord, with: deck)
        } else {
            modelContext.insert(DeckMapper.toRecord(deck))
        }

        try modelContext.save()
    }

    func deck(id: UUID) async throws -> Deck? {
        try fetchRecord(id: id).map(DeckMapper.toDomain)
    }

    func allDecks() async throws -> [Deck] {
        let descriptor = FetchDescriptor<DeckRecord>()
        let records = try modelContext.fetch(descriptor)

        return records.map(DeckMapper.toDomain)
    }

    func delete(id: UUID) async throws {
        guard let deckRecord = try fetchRecord(id: id) else {
            return
        }

        let cardRecords = try fetchCardRecords(deckID: id)
        let cardIDs = Set(cardRecords.map(\.id))
        let reviewRecords = try fetchReviewRecords(cardIDs: cardIDs)

        reviewRecords.forEach(modelContext.delete)
        cardRecords.forEach(modelContext.delete)
        modelContext.delete(deckRecord)

        try modelContext.save()
    }

    private func fetchRecord(id: UUID) throws -> DeckRecord? {
        var descriptor = FetchDescriptor<DeckRecord>(
            predicate: #Predicate { record in
                record.id == id
            }
        )
        descriptor.fetchLimit = 1

        return try modelContext.fetch(descriptor).first
    }

    private func fetchCardRecords(deckID: UUID) throws -> [CardRecord] {
        let descriptor = FetchDescriptor<CardRecord>(
            predicate: #Predicate { record in
                record.deckID == deckID
            }
        )

        return try modelContext.fetch(descriptor)
    }

    private func fetchReviewRecords(cardIDs: Set<UUID>) throws -> [ReviewRecord] {
        guard !cardIDs.isEmpty else {
            return []
        }

        let descriptor = FetchDescriptor<ReviewRecord>(
            predicate: #Predicate { record in
                cardIDs.contains(record.cardID)
            }
        )
        return try modelContext.fetch(descriptor)
    }
}
