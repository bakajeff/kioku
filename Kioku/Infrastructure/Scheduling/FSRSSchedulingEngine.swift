import Foundation
import class FSRS.FSRS
import class FSRS.FSRSDefaults
import struct FSRS.FSRSParameters

final class FSRSSchedulingEngine: SchedulingEngine, @unchecked Sendable {
    private let fsrs: FSRS

    init(configuration: SchedulerConfiguration) {
        fsrs = FSRS(
            parameters: FSRSParameters(
                requestRetention: configuration.desiredRetention,
                maximumInterval: Double(configuration.maximumInterval),
                w: FSRSDefaults.defaultWv6
            )
        )
    }

    func schedule(
        state: SchedulingState,
        rating: ReviewRating,
        reviewedAt: Date
    ) throws -> SchedulingResult {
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
