import Foundation
import enum FSRS.CardState
import enum FSRS.Rating
import struct FSRS.Card

typealias FSRSCard = FSRS.Card
typealias FSRSRating = FSRS.Rating
typealias FSRSCardState = FSRS.CardState

nonisolated enum FSRSSchedulingMapper {
    static func toFSRSCard(_ state: SchedulingState, reviewedAt: Date) -> FSRSCard {
        FSRSCard(
            due: state.dueDate,
            stability: state.stability,
            difficulty: state.difficulty,
            elapsedDays: elapsedDays(from: state.lastReviewDate, to: reviewedAt),
            scheduledDays: scheduledDays(from: state.lastReviewDate, to: state.dueDate),
            learningSteps: state.learningStep ?? 0,
            reps: state.reviewCount,
            lapses: state.lapseCount,
            state: toFSRSCardState(state.learningState),
            lastReview: state.lastReviewDate
        )
    }

    static func toDomainState(_ card: FSRSCard) -> SchedulingState {
        SchedulingState(
            dueDate: card.due,
            lastReviewDate: card.lastReview,
            stability: card.stability,
            difficulty: card.difficulty,
            learningState: toDomainLearningState(card.state),
            learningStep: learningStep(from: card),
            reviewCount: card.reps,
            lapseCount: card.lapses
        )
    }

    static func toFSRSRating(_ rating: ReviewRating) -> FSRSRating {
        switch rating {
        case .again:
            .again
        case .hard:
            .hard
        case .good:
            .good
        case .easy:
            .easy
        }
    }

    static func toFSRSCardState(_ state: LearningState) -> FSRSCardState {
        switch state {
        case .new:
            .new
        case .learning:
            .learning
        case .review:
            .review
        case .relearning:
            .relearning
        }
    }

    static func toDomainLearningState(_ state: FSRSCardState) -> LearningState {
        switch state {
        case .new:
            .new
        case .learning:
            .learning
        case .review:
            .review
        case .relearning:
            .relearning
        }
    }

    private static func elapsedDays(from lastReviewDate: Date?, to reviewedAt: Date) -> Double {
        guard let lastReviewDate else {
            return 0
        }

        return max(reviewedAt.timeIntervalSince(lastReviewDate) / 86_400, 0)
    }

    private static func scheduledDays(from lastReviewDate: Date?, to dueDate: Date) -> Double {
        guard let lastReviewDate else {
            return 0
        }

        return max(dueDate.timeIntervalSince(lastReviewDate) / 86_400, 0)
    }

    private static func learningStep(from card: FSRSCard) -> Int? {
        switch card.state {
        case .learning, .relearning:
            card.learningSteps
        case .new, .review:
            nil
        }
    }
}
