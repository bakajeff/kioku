import Foundation
import OSLog
import class FSRS.FSRS
import class FSRS.FSRSDefaults
import struct FSRS.FSRSParameters

nonisolated struct FSRSSchedulingEngine: SchedulingEngine {
    /// `FSRS` is immutable after init, so one instance can be shared across reviews.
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
            // The FSRS error is replaced by our own, so log it before it is lost.
            Logger.scheduling.error("Schedule review failed: \(error.logSummary, privacy: .public) \(error, privacy: .private)")
            throw FSRSSchedulingEngineError.schedulingFailed
        }

        return SchedulingResult(state: FSRSSchedulingMapper.toDomainState(nextCard))
    }
}
