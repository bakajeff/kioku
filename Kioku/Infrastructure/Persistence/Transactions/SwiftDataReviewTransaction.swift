import Foundation
import SwiftData

final class SwiftDataReviewTransaction: ReviewTransaction, @unchecked Sendable {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func commit(card: Card, review: Review) async throws {
        guard let cardRecord = try fetchCardRecord(id: card.id) else {
            throw DomainError.cardNotFound
        }
        let reviewRecord = try fetchReviewRecord(id: review.id)

        CardMapper.update(cardRecord, with: card)

        if let reviewRecord {
            ReviewMapper.update(reviewRecord, with: review)
        } else {
            modelContext.insert(ReviewMapper.toRecord(review))
        }

        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            throw error
        }
    }

    private func fetchCardRecord(id: UUID) throws -> CardRecord? {
        var descriptor = FetchDescriptor<CardRecord>(
            predicate: #Predicate { record in
                record.id == id
            }
        )
        descriptor.fetchLimit = 1

        return try modelContext.fetch(descriptor).first
    }

    private func fetchReviewRecord(id: UUID) throws -> ReviewRecord? {
        var descriptor = FetchDescriptor<ReviewRecord>(
            predicate: #Predicate { record in
                record.id == id
            }
        )
        descriptor.fetchLimit = 1

        return try modelContext.fetch(descriptor).first
    }
}
