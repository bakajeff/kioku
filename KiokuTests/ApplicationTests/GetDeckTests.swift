import Foundation
import Testing
@testable import Kioku

struct GetDeckTests {
    @Test func returnsDeckWhenItExists() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let getDeck = GetDeck(repository: InMemoryDeckRepository(decks: [deck]))

        let foundDeck = try await getDeck(id: deck.id)

        #expect(foundDeck == deck)
    }

    @Test func throwsWhenDeckDoesNotExist() async throws {
        let getDeck = GetDeck(repository: InMemoryDeckRepository())

        await #expect(throws: DomainError.deckNotFound) {
            try await getDeck(id: UUID())
        }
    }
}
