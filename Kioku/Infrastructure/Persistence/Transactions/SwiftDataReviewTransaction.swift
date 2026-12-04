import Foundation
import SwiftData

final class SwiftDataReviewTransaction: ReviewTransaction, @unchecked Sendable {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func commit(card: Card, review: Review) async throws {
        guard let cardRecord = try modelContext.cardRecord(id: card.id) else {
            throw DomainError.cardNotFound
        }

        do {
            CardMapper.update(cardRecord, with: card)
            try modelContext.upsert(review)
            try modelContext.save()
        } catch {
            modelContext.rollback()
            throw error
        }
    }
}
