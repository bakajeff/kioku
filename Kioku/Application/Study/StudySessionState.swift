import Foundation

nonisolated struct StudySessionState: Equatable, Sendable {
    let currentCard: Card?
    let reviewedCount: Int
    let totalCount: Int
    let scheduledCardCount: Int
    let nextReviewDate: Date?

    var isFinished: Bool {
        currentCard == nil && scheduledCardCount == 0
    }

    var isWaiting: Bool {
        currentCard == nil && scheduledCardCount > 0
    }
}
