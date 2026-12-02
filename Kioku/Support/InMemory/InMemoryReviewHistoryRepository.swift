#if DEBUG
import Foundation

actor InMemoryReviewHistoryRepository: ReviewHistoryRepository {
    private var storage: [UUID: Review]

    init(reviews: [Review] = []) {
        storage = Dictionary(uniqueKeysWithValues: reviews.map { ($0.id, $0) })
    }

    func save(_ review: Review) {
        storage[review.id] = review
    }

    func review(id: UUID) -> Review? {
        storage[id]
    }

    func reviews(cardID: UUID) -> [Review] {
        storage.values
            .filter { $0.cardID == cardID }
            .sortedByReviewChronology()
    }
}
#endif
