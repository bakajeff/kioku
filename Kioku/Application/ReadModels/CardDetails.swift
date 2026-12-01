import Foundation

nonisolated struct CardDetails: Equatable, Sendable {
    let id: UUID
    let front: String
    let back: String
    let deckName: String
    let createdAt: Date
    let updatedAt: Date
    let scheduling: CardSchedulingDetails
    let reviewHistory: [CardReviewDetails]
    let reviewSummary: CardReviewSummary
}

nonisolated struct CardSchedulingDetails: Equatable, Sendable {
    let learningState: LearningState
    let dueDate: Date
    let lastReviewDate: Date?
    let stability: Double
    let difficulty: Double
    let timeUntilDue: TimeInterval
    let timeSinceLastReview: TimeInterval?
}

nonisolated struct CardReviewDetails: Equatable, Identifiable, Sendable {
    let id: UUID
    let reviewedAt: Date
    let rating: ReviewRating
    let previousLearningState: LearningState
    let resultingLearningState: LearningState
    let previousStability: Double
    let resultingStability: Double
    let previousDifficulty: Double
    let resultingDifficulty: Double
}

nonisolated struct CardReviewSummary: Equatable, Sendable {
    let totalCount: Int
    let againCount: Int
    let hardCount: Int
    let goodCount: Int
    let easyCount: Int
}
