import Foundation

final class FSRSSchedulingEngine: SchedulingEngine, @unchecked Sendable {
    private let scheduler: FSRSScheduler

    init(configuration: SchedulerConfiguration) {
        scheduler = FSRSScheduler(configuration: configuration)
    }

    func schedule(
        state: SchedulingState,
        rating: ReviewRating,
        reviewedAt: Date
    ) throws -> SchedulingResult {
        let fsrsCard = FSRSSchedulingMapper.toFSRSCard(state, reviewedAt: reviewedAt)
        let fsrsRating = FSRSSchedulingMapper.toFSRSRating(rating)

        let nextCard = scheduler.schedule(card: fsrsCard, rating: fsrsRating, reviewedAt: reviewedAt)
        let nextState = FSRSSchedulingMapper.toDomainState(
            nextCard,
            previousLearningStep: state.learningStep
        )

        return SchedulingResult(state: nextState)
    }
}
