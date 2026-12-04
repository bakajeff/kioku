import Foundation

struct ReviewCard: Sendable {
    private let cardRepository: any CardRepository
    private let reviewTransaction: any ReviewTransaction
    private let schedulingEngine: any SchedulingEngine
    private let clock: any Clock
    private let uuidGenerator: any UUIDGenerator

    init(
        cardRepository: any CardRepository,
        reviewTransaction: any ReviewTransaction,
        schedulingEngine: any SchedulingEngine,
        clock: any Clock,
        uuidGenerator: any UUIDGenerator
    ) {
        self.cardRepository = cardRepository
        self.reviewTransaction = reviewTransaction
        self.schedulingEngine = schedulingEngine
        self.clock = clock
        self.uuidGenerator = uuidGenerator
    }

    func callAsFunction(cardID: UUID, rating: ReviewRating) async throws -> Card {
        guard let existingCard = try await cardRepository.card(id: cardID) else {
            throw DomainError.cardNotFound
        }

        let reviewedAt = clock.now
        let scheduling: SchedulingState
        do {
            scheduling = try schedulingEngine.schedule(
                state: existingCard.scheduling,
                rating: rating,
                reviewedAt: reviewedAt
            )
        } catch {
            throw DomainError.schedulingFailed
        }

        var updatedCard = existingCard
        updatedCard.scheduling = scheduling

        let review = Review(
            id: uuidGenerator.generate(),
            cardID: existingCard.id,
            reviewedAt: reviewedAt,
            rating: rating,
            previousScheduling: existingCard.scheduling,
            resultingScheduling: scheduling
        )

        try await reviewTransaction.commit(card: updatedCard, review: review)

        return updatedCard
    }
}
