import Foundation
import enum FSRS.CardState
import enum FSRS.Rating
import struct FSRS.Card
import Testing
@testable import Kioku

struct FSRSSchedulingMapperTests {
    @Test func convertsDomainStateToFSRSCard() {
        let lastReviewDate = Date(timeIntervalSince1970: 86_400)
        let dueDate = Date(timeIntervalSince1970: 259_200)
        let reviewedAt = Date(timeIntervalSince1970: 172_800)
        let state = SchedulingState(
            dueDate: dueDate,
            lastReviewDate: lastReviewDate,
            stability: 2.5,
            difficulty: 3.5,
            learningState: .review,
            learningStep: 4
        )

        let card = FSRSSchedulingMapper.toFSRSCard(state, reviewedAt: reviewedAt)

        #expect(card.due == dueDate)
        #expect(card.lastReview == lastReviewDate)
        #expect(card.stability == 2.5)
        #expect(card.difficulty == 3.5)
        #expect(card.state == .review)
        #expect(card.elapsedDays == 1)
        #expect(card.scheduledDays == 2)
    }

    @Test func convertsFSRSCardToDomainState() {
        let dueDate = Date(timeIntervalSince1970: 259_200)
        let lastReviewDate = Date(timeIntervalSince1970: 172_800)
        let card = FSRSCard(
            due: dueDate,
            stability: 4.5,
            difficulty: 5.5,
            elapsedDays: 1,
            scheduledDays: 3,
            reps: 2,
            lapses: 1,
            state: .relearning,
            lastReview: lastReviewDate
        )

        let state = FSRSSchedulingMapper.toDomainState(card, previousLearningStep: 2)

        #expect(state.dueDate == dueDate)
        #expect(state.lastReviewDate == lastReviewDate)
        #expect(state.stability == 4.5)
        #expect(state.difficulty == 5.5)
        #expect(state.learningState == .relearning)
        #expect(state.learningStep == 2)
    }

    @Test func convertsAllRatings() {
        #expect(FSRSSchedulingMapper.toFSRSRating(.again) == .again)
        #expect(FSRSSchedulingMapper.toFSRSRating(.hard) == .hard)
        #expect(FSRSSchedulingMapper.toFSRSRating(.good) == .good)
        #expect(FSRSSchedulingMapper.toFSRSRating(.easy) == .easy)
    }
}
