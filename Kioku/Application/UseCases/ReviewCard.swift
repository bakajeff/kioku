import Foundation

struct ReviewCard: Sendable {
    private let cardRepository: any CardRepository
    private let reviewHistoryRepository: any ReviewHistoryRepository
    private let schedulingEngine: any SchedulingEngine
    private let clock: any Clock
    private let uuidGenerator: any UUIDGenerator
    private let inProgressReviews: ReviewInProgressTracker

    init(
        cardRepository: any CardRepository,
        reviewHistoryRepository: any ReviewHistoryRepository,
        schedulingEngine: any SchedulingEngine,
        clock: any Clock,
        uuidGenerator: any UUIDGenerator,
        inProgressReviews: ReviewInProgressTracker = ReviewInProgressTracker()
    ) {
        self.cardRepository = cardRepository
        self.reviewHistoryRepository = reviewHistoryRepository
        self.schedulingEngine = schedulingEngine
        self.clock = clock
        self.uuidGenerator = uuidGenerator
        self.inProgressReviews = inProgressReviews
    }

    func callAsFunction(cardID: UUID, rating: ReviewRating) async throws -> Card {
        try await inProgressReviews.beginReview(cardID: cardID)
        do {
            let reviewedCard = try await review(cardID: cardID, rating: rating)
            await inProgressReviews.finishReview(cardID: cardID)
            return reviewedCard
        } catch {
            await inProgressReviews.finishReview(cardID: cardID)
            throw error
        }
    }

    private func review(cardID: UUID, rating: ReviewRating) async throws -> Card {
        guard let existingCard = try await cardRepository.card(id: cardID) else {
            throw DomainError.cardNotFound
        }

        let reviewedAt = clock.now
        let schedulingResult: SchedulingResult
        do {
            schedulingResult = try schedulingEngine.schedule(
                state: existingCard.scheduling,
                rating: rating,
                reviewedAt: reviewedAt
            )
        } catch {
            throw DomainError.schedulingFailed
        }

        var updatedCard = existingCard
        updatedCard.scheduling = schedulingResult.state

        let review = Review(
            id: uuidGenerator.generate(),
            cardID: existingCard.id,
            reviewedAt: reviewedAt,
            rating: rating,
            previousScheduling: existingCard.scheduling,
            resultingScheduling: schedulingResult.state
        )

        try await cardRepository.save(updatedCard)
        do {
            try await reviewHistoryRepository.save(review)
        } catch {
            try? await cardRepository.save(existingCard)
            throw error
        }

        return updatedCard
    }
}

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
