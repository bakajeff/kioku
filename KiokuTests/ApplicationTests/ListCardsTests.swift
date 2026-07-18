import Foundation
import Testing
@testable import Kioku

struct ListCardsTests {
    @Test func rejectsMissingDeck() async throws {
        let listCards = ListCards(deckRepository: InMemoryDeckRepository(), cardRepository: InMemoryCardRepository())

        await #expect(throws: DomainError.deckNotFound) {
            try await listCards(deckID: UUID())
        }
    }

    @Test func listsOnlyCardsForDeck() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let otherDeck = makeDeck(idValue: 2, name: "Spanish")
        let firstCard = makeCard(idValue: 1, deckID: deck.id, front: "A")
        let otherCard = makeCard(idValue: 2, deckID: otherDeck.id, front: "B")
        let listCards = ListCards(
            deckRepository: InMemoryDeckRepository(decks: [deck, otherDeck]),
            cardRepository: InMemoryCardRepository(cards: [firstCard, otherCard])
        )

        let cards = try await listCards(deckID: deck.id)

        #expect(cards == [firstCard])
    }

    @Test func sortsByFrontThenCreatedAt() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let newerAlpha = makeCard(idValue: 1, deckID: deck.id, front: "Alpha", createdAt: Date(timeIntervalSince1970: 2_000))
        let beta = makeCard(idValue: 2, deckID: deck.id, front: "Beta", createdAt: Date(timeIntervalSince1970: 1_000))
        let olderAlpha = makeCard(idValue: 3, deckID: deck.id, front: "Alpha", createdAt: Date(timeIntervalSince1970: 500))
        let listCards = ListCards(
            deckRepository: InMemoryDeckRepository(decks: [deck]),
            cardRepository: InMemoryCardRepository(cards: [newerAlpha, beta, olderAlpha])
        )

        let cards = try await listCards(deckID: deck.id)

        #expect(cards == [olderAlpha, newerAlpha, beta])
    }
}
