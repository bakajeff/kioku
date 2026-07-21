import Foundation
import Testing
@testable import Kioku

struct ReviewTests {
    @Test func preservesReviewData() {
        let cardID = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
        let previousScheduling = makeSchedulingState(stability: 1.25, difficulty: 2.25)
        let resultingScheduling = makeSchedulingState(stability: 3.25, difficulty: 4.25)

        let review = Review(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000002")!,
            cardID: cardID,
            reviewedAt: Date(timeIntervalSince1970: 9_000),
            rating: .hard,
            previousScheduling: previousScheduling,
            resultingScheduling: resultingScheduling
        )

        #expect(review.id == UUID(uuidString: "00000000-0000-0000-0000-000000000002")!)
        #expect(review.cardID == cardID)
        #expect(review.reviewedAt == Date(timeIntervalSince1970: 9_000))
        #expect(review.rating == .hard)
        #expect(review.previousScheduling == previousScheduling)
        #expect(review.resultingScheduling == resultingScheduling)
    }

    @Test func supportsEquality() {
        let cardID = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
        let firstReview = makeReview(idValue: 1, cardID: cardID)
        let secondReview = makeReview(idValue: 1, cardID: cardID)

        #expect(firstReview == secondReview)
    }

    @Test func keepsPreviousAndResultingSchedulingIndependent() {
        let cardID = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
        let review = makeReview(
            idValue: 1,
            cardID: cardID,
            previousScheduling: makeSchedulingState(stability: 1, learningState: .learning),
            resultingScheduling: makeSchedulingState(stability: 4, learningState: .review)
        )

        #expect(review.previousScheduling.stability == 1)
        #expect(review.previousScheduling.learningState == .learning)
        #expect(review.resultingScheduling.stability == 4)
        #expect(review.resultingScheduling.learningState == .review)
    }

    @Test func associatesReviewWithCard() {
        let cardID = UUID(uuidString: "00000000-0000-0000-0000-000000000042")!
        let review = makeReview(idValue: 1, cardID: cardID)

        #expect(review.cardID == cardID)
    }
}
