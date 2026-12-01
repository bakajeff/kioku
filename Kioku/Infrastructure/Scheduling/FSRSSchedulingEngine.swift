import Foundation
import class FSRS.FSRS
import class FSRS.FSRSDefaults
import struct FSRS.FSRSParameters

nonisolated struct FSRSSchedulingEngine: SchedulingEngine {
    private let configuration: SchedulerConfiguration

    init(configuration: SchedulerConfiguration) {
        self.configuration = configuration
    }

    func schedule(
        state: SchedulingState,
        rating: ReviewRating,
        reviewedAt: Date
    ) throws -> SchedulingResult {
        let fsrs = FSRS(
            parameters: FSRSParameters(
                requestRetention: configuration.desiredRetention,
                maximumInterval: Double(configuration.maximumInterval),
                w: FSRSDefaults.defaultWv6
            )
        )
        let fsrsCard = FSRSSchedulingMapper.toFSRSCard(state, reviewedAt: reviewedAt)
        let fsrsRating = FSRSSchedulingMapper.toFSRSRating(rating)
        let nextCard: FSRSCard

        do {
            nextCard = try fsrs.next(card: fsrsCard, now: reviewedAt, grade: fsrsRating).card
        } catch {
            throw FSRSSchedulingEngineError.schedulingFailed
        }

        let nextState = FSRSSchedulingMapper.toDomainState(nextCard)

        return SchedulingResult(state: nextState)
    }
}
