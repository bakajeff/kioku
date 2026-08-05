import Foundation
import SwiftData
import Testing
@testable import Kioku

struct SwiftDataReviewHistoryRepositoryTests {
    @Test func insertsReview() async throws {
        let repository = try makeRepository()
        let review = makeReview(idValue: 1, cardID: UUID())

        try await repository.save(review)

        let savedReview = try await repository.review(id: review.id)
        #expect(savedReview == review)
    }

    @Test func updatesExistingReviewWithoutDuplication() async throws {
        let repository = try makeRepository()
        let cardID = UUID()
        let review = makeReview(idValue: 1, cardID: cardID, rating: .again)
        let updatedReview = makeReview(
            idValue: 1,
            cardID: cardID,
            reviewedAt: Date(timeIntervalSince1970: 9_000),
            rating: .easy,
            resultingScheduling: makeSchedulingState(
                dueDate: Date(timeIntervalSince1970: 172_800),
                lastReviewDate: Date(timeIntervalSince1970: 9_000),
                stability: 6,
                difficulty: 4,
                learningState: .review
            )
        )
        try await repository.save(review)

        try await repository.save(updatedReview)

        let reviews = try await repository.reviews(cardID: cardID)
        #expect(reviews == [updatedReview])
    }

    @Test func readsReviewByID() async throws {
        let repository = try makeRepository()
        let review = makeReview(idValue: 1, cardID: UUID())
        try await repository.save(review)

        let savedReview = try await repository.review(id: review.id)

        #expect(savedReview == review)
    }

    @Test func listsReviewsByCard() async throws {
        let repository = try makeRepository()
        let cardID = UUID()
        let firstReview = makeReview(idValue: 1, cardID: cardID)
        let secondReview = makeReview(idValue: 2, cardID: cardID)
        try await repository.save(firstReview)
        try await repository.save(secondReview)

        let reviews = try await repository.reviews(cardID: cardID)

        #expect(reviews.map(\.id) == [firstReview.id, secondReview.id])
    }

    @Test func excludesReviewsFromOtherCards() async throws {
        let repository = try makeRepository()
        let cardID = UUID()
        let review = makeReview(idValue: 1, cardID: cardID)
        let otherReview = makeReview(idValue: 2, cardID: UUID())
        try await repository.save(review)
        try await repository.save(otherReview)

        let reviews = try await repository.reviews(cardID: cardID)

        #expect(reviews == [review])
    }

    @Test func sortsReviewsByReviewedAtThenID() async throws {
        let repository = try makeRepository()
        let cardID = UUID()
        let laterReview = makeReview(
            idValue: 3,
            cardID: cardID,
            reviewedAt: Date(timeIntervalSince1970: 3_600)
        )
        let firstTiedReview = makeReview(
            idValue: 1,
            cardID: cardID,
            reviewedAt: Date(timeIntervalSince1970: 1_800)
        )
        let secondTiedReview = makeReview(
            idValue: 2,
            cardID: cardID,
            reviewedAt: Date(timeIntervalSince1970: 1_800)
        )
        try await repository.save(laterReview)
        try await repository.save(secondTiedReview)
        try await repository.save(firstTiedReview)

        let reviews = try await repository.reviews(cardID: cardID)

        #expect(reviews.map(\.id) == [firstTiedReview.id, secondTiedReview.id, laterReview.id])
    }

    @Test func returnsEmptyListWhenCardHasNoReviews() async throws {
        let repository = try makeRepository()

        let reviews = try await repository.reviews(cardID: UUID())

        #expect(reviews.isEmpty)
    }

    @Test func persistsAllReviewFields() async throws {
        let repository = try makeRepository()
        let review = makeReview(
            idValue: 1,
            cardID: UUID(uuidString: "00000000-0000-0000-0000-000000000010")!,
            reviewedAt: Date(timeIntervalSince1970: 11_000),
            rating: .hard,
            previousScheduling: makeSchedulingState(
                dueDate: Date(timeIntervalSince1970: 10_000),
                lastReviewDate: Date(timeIntervalSince1970: 8_000),
                stability: 1.5,
                difficulty: 7.5,
                learningState: .learning,
                learningStep: 1,
                reviewCount: 5,
                lapseCount: 1
            ),
            resultingScheduling: makeSchedulingState(
                dueDate: Date(timeIntervalSince1970: 12_000),
                lastReviewDate: Date(timeIntervalSince1970: 11_000),
                stability: 2.5,
                difficulty: 6.5,
                learningState: .relearning,
                learningStep: 2,
                reviewCount: 6,
                lapseCount: 2
            )
        )

        try await repository.save(review)

        let savedReview = try await repository.review(id: review.id)
        #expect(savedReview == review)
        #expect(savedReview?.previousScheduling == review.previousScheduling)
        #expect(savedReview?.resultingScheduling == review.resultingScheduling)
    }

    @Test func returnsNilForMissingID() async throws {
        let repository = try makeRepository()

        let review = try await repository.review(id: UUID())

        #expect(review == nil)
    }

    private func makeRepository() throws -> SwiftDataReviewHistoryRepository {
        let container = try ModelContainerFactory.make(isStoredInMemoryOnly: true)
        let context = ModelContext(container)
        return SwiftDataReviewHistoryRepository(modelContext: context)
    }
}
