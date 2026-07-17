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

    private func fetchRecord(id: UUID) throws -> DeckRecord? {
        var descriptor = FetchDescriptor<DeckRecord>(
            predicate: #Predicate { record in
                record.id == id
            }
        )
        descriptor.fetchLimit = 1

        return try modelContext.fetch(descriptor).first
    }
}
