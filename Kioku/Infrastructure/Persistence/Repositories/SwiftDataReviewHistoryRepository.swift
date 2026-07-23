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
        guard let record = try fetchRecord(id: id) else {
            return nil
        }

        return try ReviewMapper.toDomain(record)
    }

    func reviews(cardID: UUID) async throws -> [Review] {
        let descriptor = FetchDescriptor<ReviewRecord>(
            predicate: #Predicate { record in
                record.cardID == cardID
            }
        )
        let records = try modelContext.fetch(descriptor)

        return try records.map { try ReviewMapper.toDomain($0) }.sortedByReviewChronology()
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
