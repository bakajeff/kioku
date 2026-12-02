import Foundation
import Testing
@testable import Kioku

struct ReviewChronologyTests {
    @Test func sortsByReviewedAtThenID() {
        let cardID = UUID()
        let laterReview = makeReview(idValue: 3, cardID: cardID, reviewedAt: Date(timeIntervalSince1970: 3_600))
        let firstTiedReview = makeReview(idValue: 1, cardID: cardID, reviewedAt: Date(timeIntervalSince1970: 1_800))
        let secondTiedReview = makeReview(idValue: 2, cardID: cardID, reviewedAt: Date(timeIntervalSince1970: 1_800))

        let reviews = [laterReview, secondTiedReview, firstTiedReview].sortedByReviewChronology()

        #expect(reviews.map(\.id) == [firstTiedReview.id, secondTiedReview.id, laterReview.id])
    }
}
