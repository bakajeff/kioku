import Foundation
import Testing
@testable import Kioku

struct DeleteDeckTests {
    @Test func deletesExistingDeckWithoutAffectingOthers() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let otherDeck = makeDeck(idValue: 2, name: "Spanish")
        let deckRepository = InMemoryDeckRepository(decks: [deck, otherDeck])
        let deleteDeck = DeleteDeck(repository: deckRepository)

        try await deleteDeck(id: deck.id)

        #expect(await deckRepository.deck(id: deck.id) == nil)
        #expect(await deckRepository.deck(id: otherDeck.id) == otherDeck)
    }

    @Test func rejectsMissingDeck() async throws {
        let deleteDeck = DeleteDeck(repository: InMemoryDeckRepository())

        await #expect(throws: DomainError.deckNotFound) {
            try await deleteDeck(id: UUID())
        }
    }
}
