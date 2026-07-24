import Foundation
import Testing
@testable import Kioku

struct DeleteDeckTests {
    @Test func deletesDeckCardsAndReviews() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let otherDeck = makeDeck(idValue: 2, name: "Spanish")
        let card = makeCard(idValue: 1, deckID: deck.id, front: "Question")
        let otherCard = makeCard(idValue: 2, deckID: otherDeck.id, front: "Other")
        let review = makeReview(idValue: 1, cardID: card.id)
        let otherReview = makeReview(idValue: 2, cardID: otherCard.id)
        let cardRepository = InMemoryCardRepository(cards: [card, otherCard])
        let reviewHistoryRepository = InMemoryReviewHistoryRepository(reviews: [review, otherReview])
        let deckRepository = InMemoryDeckRepository(
            decks: [deck, otherDeck],
            cardRepository: cardRepository,
            reviewHistoryRepository: reviewHistoryRepository
        )
        let deleteDeck = DeleteDeck(repository: deckRepository)

        try await deleteDeck(id: deck.id)

        #expect(await deckRepository.deck(id: deck.id) == nil)
        #expect(await cardRepository.card(id: card.id) == nil)
        #expect(await reviewHistoryRepository.reviews(cardID: card.id).isEmpty)
        #expect(await deckRepository.deck(id: otherDeck.id) == otherDeck)
        #expect(await cardRepository.card(id: otherCard.id) == otherCard)
        #expect(await reviewHistoryRepository.review(id: otherReview.id) == otherReview)
    }

    @Test func rejectsMissingDeck() async throws {
        let deleteDeck = DeleteDeck(repository: InMemoryDeckRepository())

        await #expect(throws: DomainError.deckNotFound) {
            try await deleteDeck(id: UUID())
        }
    }
}
