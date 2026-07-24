import Foundation

struct GetCardDetails: Sendable {
    private let deckRepository: any DeckRepository
    private let cardRepository: any CardRepository
    private let reviewHistoryRepository: any ReviewHistoryRepository
    private let clock: any Clock

    init(
        deckRepository: any DeckRepository,
        cardRepository: any CardRepository,
        reviewHistoryRepository: any ReviewHistoryRepository,
        clock: any Clock
    ) {
        self.deckRepository = deckRepository
        self.cardRepository = cardRepository
        self.reviewHistoryRepository = reviewHistoryRepository
        self.clock = clock
    }

    func callAsFunction(cardID: UUID) async throws -> CardDetails {
        guard let card = try await cardRepository.card(id: cardID) else {
            throw DomainError.cardNotFound
        }
        guard let deck = try await deckRepository.deck(id: card.deckID) else {
            throw DomainError.deckNotFound
        }

        let now = clock.now
        let reviews = try await reviewHistoryRepository.reviews(cardID: cardID).sortedByReviewChronology()

        return CardDetails(
            id: card.id,
            front: card.front,
            back: card.back,
            deckName: deck.name,
            createdAt: card.createdAt,
            updatedAt: card.updatedAt,
            scheduling: CardSchedulingDetails(
                learningState: card.scheduling.learningState,
                dueDate: card.scheduling.dueDate,
                lastReviewDate: card.scheduling.lastReviewDate,
                stability: card.scheduling.stability,
                difficulty: card.scheduling.difficulty,
                timeUntilDue: card.scheduling.dueDate.timeIntervalSince(now),
                timeSinceLastReview: card.scheduling.lastReviewDate.map { now.timeIntervalSince($0) }
            ),
            reviewHistory: reviews.map(Self.makeReviewDetails),
            reviewSummary: Self.makeReviewSummary(reviews)
        )
    }

    private static func makeReviewDetails(_ review: Review) -> CardReviewDetails {
        CardReviewDetails(
            id: review.id,
            reviewedAt: review.reviewedAt,
            rating: review.rating,
            previousLearningState: review.previousScheduling.learningState,
            resultingLearningState: review.resultingScheduling.learningState,
            previousStability: review.previousScheduling.stability,
            resultingStability: review.resultingScheduling.stability,
            previousDifficulty: review.previousScheduling.difficulty,
            resultingDifficulty: review.resultingScheduling.difficulty
        )
    }

    private static func makeReviewSummary(_ reviews: [Review]) -> CardReviewSummary {
        CardReviewSummary(
            totalCount: reviews.count,
            againCount: reviews.filter { $0.rating == .again }.count,
            hardCount: reviews.filter { $0.rating == .hard }.count,
            goodCount: reviews.filter { $0.rating == .good }.count,
            easyCount: reviews.filter { $0.rating == .easy }.count
        )
    }
}
