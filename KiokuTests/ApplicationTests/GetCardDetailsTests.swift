import Foundation
import Testing
@testable import Kioku

struct GetCardDetailsTests {
    @Test func returnsCardWithItsDeckNameAndReviews() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let card = makeCard(idValue: 1, deckID: deck.id, front: "こんにちは", back: "Hello")
        let review = makeReview(idValue: 1, cardID: card.id)
        let getCardDetails = makeUseCase(deck: deck, card: card, reviews: [review])

        let details = try await getCardDetails(cardID: card.id)

        #expect(details == CardDetails(card: card, deckName: "Japanese", reviews: [review]))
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

    @Test func returnsEmptyHistoryWhenThereAreNoReviews() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let card = makeCard(idValue: 1, deckID: deck.id, front: "Question")
        let getCardDetails = makeUseCase(deck: deck, card: card)

        let details = try await getCardDetails(cardID: card.id)

        #expect(details.reviews.isEmpty)
    }

    @Test func excludesReviewsOfOtherCards() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let card = makeCard(idValue: 1, deckID: deck.id, front: "Question")
        let review = makeReview(idValue: 1, cardID: card.id)
        let otherReview = makeReview(idValue: 2, cardID: UUID())
        let getCardDetails = makeUseCase(deck: deck, card: card, reviews: [review, otherReview])

        let details = try await getCardDetails(cardID: card.id)

        #expect(details.reviews == [review])
    }

    @Test func sortsReviewsChronologically() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let card = makeCard(idValue: 1, deckID: deck.id, front: "Question")
        let latest = makeReview(idValue: 3, cardID: card.id, reviewedAt: Date(timeIntervalSince1970: 9_000))
        let tiedSecond = makeReview(idValue: 2, cardID: card.id, reviewedAt: Date(timeIntervalSince1970: 7_000))
        let tiedFirst = makeReview(idValue: 1, cardID: card.id, reviewedAt: Date(timeIntervalSince1970: 7_000))
        let getCardDetails = makeUseCase(deck: deck, card: card, reviews: [latest, tiedSecond, tiedFirst])

        let details = try await getCardDetails(cardID: card.id)

        #expect(details.reviews.map(\.id) == [tiedFirst.id, tiedSecond.id, latest.id])
    }

    private func makeUseCase(
        deck: Deck? = nil,
        card: Card? = nil,
        reviews: [Review] = []
    ) -> GetCardDetails {
        GetCardDetails(
            deckRepository: InMemoryDeckRepository(decks: deck.map { [$0] } ?? []),
            cardRepository: InMemoryCardRepository(cards: card.map { [$0] } ?? []),
            reviewHistoryRepository: InMemoryReviewHistoryRepository(reviews: reviews)
        )
    }
}
