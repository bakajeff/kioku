import Foundation
import Testing
@testable import Kioku

struct InMemoryReviewHistoryRepositoryTests {
    @Test func insertsReview() async throws {
        let repository: any ReviewHistoryRepository = InMemoryReviewHistoryRepository()
        let review = makeReview(idValue: 1, cardID: UUID())

        try await repository.save(review)

        let savedReview = try await repository.review(id: review.id)
        #expect(savedReview == review)
    }

    @Test func updatesExistingReviewWithoutDuplication() async throws {
        let cardID = UUID()
        let repository: any ReviewHistoryRepository = InMemoryReviewHistoryRepository()
        let review = makeReview(idValue: 1, cardID: cardID, rating: .again)
        let updatedReview = makeReview(idValue: 1, cardID: cardID, rating: .easy)
        try await repository.save(review)

        try await repository.save(updatedReview)

        let reviews = try await repository.reviews(cardID: cardID)
        #expect(reviews == [updatedReview])
    }

    @Test func readsReviewByID() async throws {
        let review = makeReview(idValue: 1, cardID: UUID())
        let repository: any ReviewHistoryRepository = InMemoryReviewHistoryRepository(reviews: [review])

        let savedReview = try await repository.review(id: review.id)

        #expect(savedReview == review)
    }

    @Test func listsReviewsByCard() async throws {
        let cardID = UUID()
        let firstReview = makeReview(idValue: 1, cardID: cardID)
        let secondReview = makeReview(idValue: 2, cardID: cardID)
        let repository: any ReviewHistoryRepository = InMemoryReviewHistoryRepository(
            reviews: [firstReview, secondReview]
        )

        let reviews = try await repository.reviews(cardID: cardID)

        #expect(reviews.map(\.id) == [firstReview.id, secondReview.id])
    }

    @Test func excludesReviewsFromOtherCards() async throws {
        let cardID = UUID()
        let otherCardID = UUID()
        let review = makeReview(idValue: 1, cardID: cardID)
        let otherReview = makeReview(idValue: 2, cardID: otherCardID)
        let repository: any ReviewHistoryRepository = InMemoryReviewHistoryRepository(
            reviews: [review, otherReview]
        )

        let reviews = try await repository.reviews(cardID: cardID)

        #expect(reviews == [review])
    }

    @Test func sortsReviewsByReviewedAtThenID() async throws {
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
        let repository: any ReviewHistoryRepository = InMemoryReviewHistoryRepository(
            reviews: [laterReview, secondTiedReview, firstTiedReview]
        )

        let reviews = try await repository.reviews(cardID: cardID)

        #expect(reviews.map(\.id) == [firstTiedReview.id, secondTiedReview.id, laterReview.id])
    }

    @Test func returnsEmptyListWhenCardHasNoReviews() async throws {
        let repository: any ReviewHistoryRepository = InMemoryReviewHistoryRepository()

        let reviews = try await repository.reviews(cardID: UUID())

        #expect(reviews.isEmpty)
    }
}
