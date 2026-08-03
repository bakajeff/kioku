import Foundation
import SwiftData
import Testing
@testable import Kioku

struct SwiftDataReviewTransactionTests {
    @Test func commitsCardAndReviewTogether() async throws {
        let context = try makeModelContext()
        let cardRepository = SwiftDataCardRepository(modelContext: context)
        let reviewHistoryRepository = SwiftDataReviewHistoryRepository(modelContext: context)
        let transaction = SwiftDataReviewTransaction(modelContext: context)
        let card = makeCard(idValue: 1, deckID: UUID(), front: "Question")
        let resultingScheduling = makeSchedulingState(
            dueDate: Date(timeIntervalSince1970: 20_000),
            lastReviewDate: Date(timeIntervalSince1970: 9_000)
        )
        var updatedCard = card
        updatedCard.scheduling = resultingScheduling
        let review = makeReview(
            idValue: 1,
            cardID: card.id,
            resultingScheduling: resultingScheduling
        )
        try await cardRepository.save(card)

        try await transaction.commit(card: updatedCard, review: review)

        #expect(try await cardRepository.card(id: card.id) == updatedCard)
        #expect(try await reviewHistoryRepository.review(id: review.id) == review)
    }

    @Test func rejectsMissingCardWithoutSavingReview() async throws {
        let context = try makeModelContext()
        let reviewHistoryRepository = SwiftDataReviewHistoryRepository(modelContext: context)
        let transaction = SwiftDataReviewTransaction(modelContext: context)
        let card = makeCard(idValue: 1, deckID: UUID(), front: "Question")
        let review = makeReview(idValue: 1, cardID: card.id)

        await #expect(throws: DomainError.cardNotFound) {
            try await transaction.commit(card: card, review: review)
        }
        #expect(try await reviewHistoryRepository.review(id: review.id) == nil)
    }

    private func makeModelContext() throws -> ModelContext {
        let container = try ModelContainerFactory.make(isStoredInMemoryOnly: true)
        return ModelContext(container)
    }
}
