import Foundation
import SwiftData

final class SwiftDataDeckRepository: DeckRepository, @unchecked Sendable {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func save(_ deck: Deck) async throws {
        try modelContext.upsert(deck)
        try modelContext.save()
    }

    func deck(id: UUID) async throws -> Deck? {
        try modelContext.deckRecord(id: id).map(DeckMapper.toDomain)
    }

    func allDecks() async throws -> [Deck] {
        try modelContext.fetch(FetchDescriptor<DeckRecord>()).map(DeckMapper.toDomain)
    }

    func delete(id: UUID) async throws {
        guard let deckRecord = try modelContext.deckRecord(id: id) else {
            return
        }

        let cardRecords = try modelContext.cardRecords(deckID: id)
        try modelContext.reviewRecords(cardIDs: Set(cardRecords.map(\.id))).forEach(modelContext.delete)
        cardRecords.forEach(modelContext.delete)
        modelContext.delete(deckRecord)
        try modelContext.save()
    }
}
