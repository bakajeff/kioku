import Foundation

actor ReviewInProgressTracker {
    private var cardIDsBeingReviewed: Set<UUID> = []

    func beginReview(cardID: UUID) throws {
        guard !cardIDsBeingReviewed.contains(cardID) else {
            throw DomainError.reviewAlreadyInProgress
        }

        cardIDsBeingReviewed.insert(cardID)
    }

    func finishReview(cardID: UUID) {
        cardIDsBeingReviewed.remove(cardID)
    }
}
