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
        try modelContext.upsert(review)
        try modelContext.save()
    }

    func review(id: UUID) async throws -> Review? {
        try modelContext.reviewRecord(id: id).map(ReviewMapper.toDomain)
    }

    func reviews(cardID: UUID) async throws -> [Review] {
        try modelContext.reviewRecords(cardID: cardID).map(ReviewMapper.toDomain).sortedByReviewChronology()
    }
}
