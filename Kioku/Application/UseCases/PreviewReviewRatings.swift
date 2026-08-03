import Foundation

struct PreviewReviewRatings: Sendable {
    private let schedulingEngine: any SchedulingEngine
    private let clock: any Clock

    init(schedulingEngine: any SchedulingEngine, clock: any Clock) {
        self.schedulingEngine = schedulingEngine
        self.clock = clock
    }

    func callAsFunction(card: Card) throws -> [ReviewRating: TimeInterval] {
        let reviewedAt = clock.now

        return try Dictionary(
            uniqueKeysWithValues: ReviewRating.allCases.map { rating in
                let result = try schedulingEngine.schedule(
                    state: card.scheduling,
                    rating: rating,
                    reviewedAt: reviewedAt
                )
                let interval = max(result.state.dueDate.timeIntervalSince(reviewedAt), 0)
                return (rating, interval)
            }
        )
    }
}
