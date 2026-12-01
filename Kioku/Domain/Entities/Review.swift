import Foundation

nonisolated struct Review: Equatable, Identifiable, Sendable {
    let id: UUID
    let cardID: UUID
    let reviewedAt: Date
    let rating: ReviewRating
    let previousScheduling: SchedulingState
    let resultingScheduling: SchedulingState
}
