import Foundation

nonisolated struct StudySessionState: Equatable, Sendable {
    static let notStarted = StudySessionState(
        currentCard: nil,
        reviewedCount: 0,
        totalCount: 0,
        scheduledCardCount: 0,
        nextReviewDate: nil
    )

    let currentCard: Card?
    let reviewedCount: Int
    let totalCount: Int
    let scheduledCardCount: Int
    let nextReviewDate: Date?

    /// No card was due when the session started.
    var isEmpty: Bool {
        totalCount == 0
    }

    /// Every due card was reviewed, and none comes back later in the session.
    var isFinished: Bool {
        !isEmpty && currentCard == nil && scheduledCardCount == 0
    }

    /// Cards remain, but none is due yet: the next one is due at `nextReviewDate`.
    var isWaiting: Bool {
        currentCard == nil && scheduledCardCount > 0
    }
}
