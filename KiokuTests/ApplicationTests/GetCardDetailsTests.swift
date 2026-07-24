import Foundation
import Testing
@testable import Kioku

struct GetCardDetailsTests {
    @Test func returnsDetailsForExistingCard() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let scheduling = makeSchedulingState(
            dueDate: Date(timeIntervalSince1970: 12_000),
            lastReviewDate: Date(timeIntervalSince1970: 8_000),
            stability: 3.25,
            difficulty: 4.75,
            learningState: .review
        )
        let card = makeCard(
            idValue: 1,
            deckID: deck.id,
            front: "こんにちは",
            back: "Hello",
            createdAt: Date(timeIntervalSince1970: 1_000),
            updatedAt: Date(timeIntervalSince1970: 2_000),
            scheduling: scheduling
        )
        let getCardDetails = makeUseCase(deck: deck, card: card)

        let details = try await getCardDetails(cardID: card.id)

        #expect(details.id == card.id)
        #expect(details.front == "こんにちは")
        #expect(details.back == "Hello")
        #expect(details.deckName == "Japanese")
        #expect(details.createdAt == card.createdAt)
        #expect(details.updatedAt == card.updatedAt)
        #expect(details.scheduling.learningState == .review)
        #expect(details.scheduling.dueDate == scheduling.dueDate)
        #expect(details.scheduling.lastReviewDate == scheduling.lastReviewDate)
        #expect(details.scheduling.stability == 3.25)
        #expect(details.scheduling.difficulty == 4.75)
    }

    @Test func rejectsMissingCard() async throws {
        let getCardDetails = makeUseCase()

        await #expect(throws: DomainError.cardNotFound) {
            try await getCardDetails(cardID: UUID())
        }
    }

    @Test func rejectsMissingDeckForCard() async throws {
        let card = makeCard(idValue: 1, deckID: UUID(), front: "Question")
        let getCardDetails = makeUseCase(card: card)

        await #expect(throws: DomainError.deckNotFound) {
            try await getCardDetails(cardID: card.id)
        }
    }

    @Test func returnsEmptyHistoryAndSummaryWhenThereAreNoReviews() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let card = makeCard(idValue: 1, deckID: deck.id, front: "Question")
        let getCardDetails = makeUseCase(deck: deck, card: card)

        let details = try await getCardDetails(cardID: card.id)

        #expect(details.reviewHistory.isEmpty)
        #expect(details.reviewSummary == CardReviewSummary(
            totalCount: 0,
            againCount: 0,
            hardCount: 0,
            goodCount: 0,
            easyCount: 0
        ))
    }

    @Test func computesReviewSummaryFromHistory() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let card = makeCard(idValue: 1, deckID: deck.id, front: "Question")
        let reviews = [
            makeReview(idValue: 1, cardID: card.id, rating: .again),
            makeReview(idValue: 2, cardID: card.id, rating: .hard),
            makeReview(idValue: 3, cardID: card.id, rating: .good),
            makeReview(idValue: 4, cardID: card.id, rating: .good),
            makeReview(idValue: 5, cardID: card.id, rating: .easy)
        ]
        let getCardDetails = makeUseCase(deck: deck, card: card, reviews: reviews)

        let details = try await getCardDetails(cardID: card.id)

        #expect(details.reviewSummary == CardReviewSummary(
            totalCount: 5,
            againCount: 1,
            hardCount: 1,
            goodCount: 2,
            easyCount: 1
        ))
    }

    @Test func sortsReviewHistoryChronologically() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let card = makeCard(idValue: 1, deckID: deck.id, front: "Question")
        let latest = makeReview(
            idValue: 3,
            cardID: card.id,
            reviewedAt: Date(timeIntervalSince1970: 9_000),
            rating: .easy
        )
        let tiedSecond = makeReview(
            idValue: 2,
            cardID: card.id,
            reviewedAt: Date(timeIntervalSince1970: 7_000),
            rating: .hard
        )
        let tiedFirst = makeReview(
            idValue: 1,
            cardID: card.id,
            reviewedAt: Date(timeIntervalSince1970: 7_000),
            rating: .again
        )
        let getCardDetails = makeUseCase(deck: deck, card: card, reviews: [latest, tiedSecond, tiedFirst])

        let details = try await getCardDetails(cardID: card.id)

        #expect(details.reviewHistory.map(\.id) == [tiedFirst.id, tiedSecond.id, latest.id])
    }

    @Test func mapsReviewStateChanges() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let card = makeCard(idValue: 1, deckID: deck.id, front: "Question")
        let review = makeReview(
            idValue: 1,
            cardID: card.id,
            rating: .again,
            previousScheduling: makeSchedulingState(
                stability: 1.5,
                difficulty: 2.5,
                learningState: .new
            ),
            resultingScheduling: makeSchedulingState(
                stability: 3.5,
                difficulty: 4.5,
                learningState: .learning
            )
        )
        let getCardDetails = makeUseCase(deck: deck, card: card, reviews: [review])

        let details = try await getCardDetails(cardID: card.id)

        #expect(details.reviewHistory == [
            CardReviewDetails(
                id: review.id,
                reviewedAt: review.reviewedAt,
                rating: .again,
                previousLearningState: .new,
                resultingLearningState: .learning,
                previousStability: 1.5,
                resultingStability: 3.5,
                previousDifficulty: 2.5,
                resultingDifficulty: 4.5
            )
        ])
    }

    @Test func usesClockForTemporalDetails() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let now = Date(timeIntervalSince1970: 10_000)
        let card = makeCard(
            idValue: 1,
            deckID: deck.id,
            front: "Question",
            scheduling: makeSchedulingState(
                dueDate: Date(timeIntervalSince1970: 10_300),
                lastReviewDate: Date(timeIntervalSince1970: 9_000)
            )
        )
        let getCardDetails = makeUseCase(deck: deck, card: card, now: now)

        let details = try await getCardDetails(cardID: card.id)

        #expect(details.scheduling.timeUntilDue == 300)
        #expect(details.scheduling.timeSinceLastReview == 1_000)
    }

    private func makeUseCase(
        deck: Deck? = nil,
        card: Card? = nil,
        reviews: [Review] = [],
        now: Date = Date(timeIntervalSince1970: 10_000)
    ) -> GetCardDetails {
        let decks = deck.map { [$0] } ?? []
        let cards = card.map { [$0] } ?? []

        return GetCardDetails(
            deckRepository: InMemoryDeckRepository(decks: decks),
            cardRepository: InMemoryCardRepository(cards: cards),
            reviewHistoryRepository: InMemoryReviewHistoryRepository(reviews: reviews),
            clock: FixedClock(now: now)
        )
    }
}
