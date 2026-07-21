import Foundation
import SwiftData

// ModelContext is not Sendable; this repository follows the existing app pattern
// of receiving one context from the MainActor composition root.
final class SwiftDataReviewHistoryRepository: ReviewHistoryRepository, @unchecked Sendable {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func save(_ review: Review) async throws {
        if let existingRecord = try fetchRecord(id: review.id) {
            ReviewMapper.update(existingRecord, with: review)
        } else {
            modelContext.insert(ReviewMapper.toRecord(review))
        }

        try modelContext.save()
    }

    func review(id: UUID) async throws -> Review? {
        try fetchRecord(id: id).map(ReviewMapper.toDomain)
    }

    func reviews(cardID: UUID) async throws -> [Review] {
        let descriptor = FetchDescriptor<ReviewRecord>(
            predicate: #Predicate { record in
                record.cardID == cardID
            }
        )
        let records = try modelContext.fetch(descriptor)

        return records.map(ReviewMapper.toDomain).sortedByReviewChronology()
    }

    private func fetchRecord(id: UUID) throws -> ReviewRecord? {
        var descriptor = FetchDescriptor<ReviewRecord>(
            predicate: #Predicate { record in
                record.id == id
            }
        )
        descriptor.fetchLimit = 1

        return try modelContext.fetch(descriptor).first
    }
}
