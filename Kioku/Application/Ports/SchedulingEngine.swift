import Foundation

nonisolated protocol SchedulingEngine: Sendable {
    func schedule(
        state: SchedulingState,
        rating: ReviewRating,
        reviewedAt: Date
    ) throws -> SchedulingResult
}
