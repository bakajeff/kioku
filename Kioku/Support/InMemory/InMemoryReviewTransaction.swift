#if DEBUG
import Foundation

struct InMemoryReviewTransaction: ReviewTransaction {
    let cardRepository: any CardRepository
    let reviewHistoryRepository: any ReviewHistoryRepository

    func commit(card: Card, review: Review) async throws {
        try await cardRepository.save(card)
        try await reviewHistoryRepository.save(review)
    }
}
#endif
