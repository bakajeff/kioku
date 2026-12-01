import Foundation
import Testing
@testable import Kioku

struct PreviewReviewRatingsTests {
    @Test func previewsEveryRatingFromCurrentCardStateAndClock() throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let card = makeCard(idValue: 1, deckID: UUID(), front: "Question")
        let engine = PreviewRecordingSchedulingEngine(reviewedAt: now)
        let preview = PreviewReviewRatings(
            schedulingEngine: engine,
            clock: FixedClock(now: now)
        )

        let intervals = try preview(card: card)

        #expect(intervals == [
            .again: 60,
            .hard: 300,
            .good: 86_400,
            .easy: 345_600
        ])
        #expect(engine.receivedStates == Array(repeating: card.scheduling, count: 4))
        #expect(engine.receivedRatings == ReviewRating.allCases)
    }
}

private final nonisolated class PreviewRecordingSchedulingEngine: SchedulingEngine, @unchecked Sendable {
    private let reviewedAt: Date
    private let lock = NSLock()
    private var states: [SchedulingState] = []
    private var ratings: [ReviewRating] = []

    init(reviewedAt: Date) {
        self.reviewedAt = reviewedAt
    }

    var receivedStates: [SchedulingState] {
        lock.withLock { states }
    }

    var receivedRatings: [ReviewRating] {
        lock.withLock { ratings }
    }

    func schedule(
        state: SchedulingState,
        rating: ReviewRating,
        reviewedAt: Date
    ) -> SchedulingResult {
        lock.withLock {
            states.append(state)
            ratings.append(rating)
        }

        let intervals: [ReviewRating: TimeInterval] = [
            .again: 60,
            .hard: 300,
            .good: 86_400,
            .easy: 345_600
        ]
        var result = state
        result.dueDate = self.reviewedAt.addingTimeInterval(intervals[rating] ?? 0)
        return SchedulingResult(state: result)
    }
}
