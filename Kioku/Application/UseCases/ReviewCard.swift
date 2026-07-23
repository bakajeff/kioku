import Foundation

@MainActor
final class ReviewCard: @unchecked Sendable {
    private let cardRepository: any CardRepository
    private let reviewHistoryRepository: any ReviewHistoryRepository
    private let schedulingEngine: any SchedulingEngine
    private let clock: any Clock
    private let uuidGenerator: any UUIDGenerator
    private var cardIDsBeingReviewed: Set<UUID> = []

    init(
        cardRepository: any CardRepository,
        reviewHistoryRepository: any ReviewHistoryRepository,
        schedulingEngine: any SchedulingEngine,
        clock: any Clock,
        uuidGenerator: any UUIDGenerator
    ) {
        self.cardRepository = cardRepository
        self.reviewHistoryRepository = reviewHistoryRepository
        self.schedulingEngine = schedulingEngine
        self.clock = clock
        self.uuidGenerator = uuidGenerator
    }

    func callAsFunction(cardID: UUID, rating: ReviewRating) async throws -> Card {
        guard !cardIDsBeingReviewed.contains(cardID) else {
            throw DomainError.reviewAlreadyInProgress
        }
        cardIDsBeingReviewed.insert(cardID)
        defer {
            cardIDsBeingReviewed.remove(cardID)
        }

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
