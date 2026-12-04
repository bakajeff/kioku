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
        #expect(try await reviewHistoryRepository.reviews(cardID: review.cardID) == [review])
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
        #expect(try await reviewHistoryRepository.reviews(cardID: review.cardID).isEmpty)
    }

    @Test func preservesFSRSCountersAfterPersistenceReload() async throws {
        let container = try ModelContainerFactory.make(isStoredInMemoryOnly: true)
        let firstContext = ModelContext(container)
        let firstCardRepository = SwiftDataCardRepository(modelContext: firstContext)
        let firstReviewDate = Date(timeIntervalSince1970: 10_000)
        let card = makeCard(
            idValue: 1,
            deckID: UUID(),
            front: "Question",
            scheduling: .new(dueDate: firstReviewDate)
        )
        try await firstCardRepository.save(card)
        let firstReviewCard = ReviewCard(
            cardRepository: firstCardRepository,
            reviewTransaction: SwiftDataReviewTransaction(modelContext: firstContext),
            schedulingEngine: FSRSSchedulingEngine(configuration: try SchedulerConfiguration()),
            clock: FixedClock(now: firstReviewDate),
            uuidGenerator: FixedUUIDGenerator(
                uuid: UUID(uuidString: "00000000-0000-0000-0000-000000000901")!
            )
        )

        let firstResult = try await firstReviewCard(cardID: card.id, rating: .easy)

        #expect(firstResult.scheduling.reviewCount == 1)
        #expect(firstResult.scheduling.lapseCount == 0)

        let secondContext = ModelContext(container)
        let secondCardRepository = SwiftDataCardRepository(modelContext: secondContext)
        let reloadedCard = try #require(try await secondCardRepository.card(id: card.id))
        #expect(reloadedCard.scheduling.reviewCount == 1)
        #expect(reloadedCard.scheduling.lapseCount == 0)
        let secondReviewCard = ReviewCard(
            cardRepository: secondCardRepository,
            reviewTransaction: SwiftDataReviewTransaction(modelContext: secondContext),
            schedulingEngine: FSRSSchedulingEngine(configuration: try SchedulerConfiguration()),
            clock: FixedClock(now: reloadedCard.scheduling.dueDate),
            uuidGenerator: FixedUUIDGenerator(
                uuid: UUID(uuidString: "00000000-0000-0000-0000-000000000902")!
            )
        )

        let secondResult = try await secondReviewCard(cardID: card.id, rating: .again)

        #expect(secondResult.scheduling.reviewCount == 2)
        #expect(secondResult.scheduling.lapseCount == 1)
        let persistedSecondResult = try #require(try await secondCardRepository.card(id: card.id))
        #expect(persistedSecondResult.scheduling == secondResult.scheduling)
        let reviewRepository = SwiftDataReviewHistoryRepository(modelContext: secondContext)
        let secondReview = try #require(
            try await reviewRepository.reviews(cardID: card.id).first {
                $0.id == UUID(uuidString: "00000000-0000-0000-0000-000000000902")!
            }
        )
        #expect(secondReview.previousScheduling.reviewCount == 1)
        #expect(secondReview.previousScheduling.lapseCount == 0)
        #expect(secondReview.resultingScheduling.reviewCount == 2)
        #expect(secondReview.resultingScheduling.lapseCount == 1)
    }

    private func makeModelContext() throws -> ModelContext {
        let container = try ModelContainerFactory.make(isStoredInMemoryOnly: true)
        return ModelContext(container)
    }
}
