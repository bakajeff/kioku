import Foundation
import Testing
@testable import Kioku

struct ListDecksTests {
    @Test func returnsOnlyUnarchivedDecks() async throws {
        let activeDeck = makeDeck(idValue: 1, name: "Active", isArchived: false)
        let archivedDeck = makeDeck(idValue: 2, name: "Archived", isArchived: true)
        let listDecks = ListDecks(repository: InMemoryDeckRepository(decks: [activeDeck, archivedDeck]))

        let decks = try await listDecks()

        #expect(decks == [activeDeck])
    }

    @Test func sortsDecksByName() async throws {
        let zDeck = makeDeck(idValue: 1, name: "Zebra")
        let aDeck = makeDeck(idValue: 2, name: "Apple")
        let listDecks = ListDecks(repository: InMemoryDeckRepository(decks: [zDeck, aDeck]))

        let decks = try await listDecks()

        #expect(decks.map(\.name) == ["Apple", "Zebra"])
    }

    @Test func returnsEmptyListWhenThereAreNoDecks() async throws {
        let listDecks = ListDecks(repository: InMemoryDeckRepository())

        let decks = try await listDecks()

        #expect(decks.isEmpty)
    }

    private func makeDeck(idValue: Int, name: String, isArchived: Bool = false) -> Deck {
        Deck(
            id: UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", idValue))!,
            name: name,
            createdAt: Date(timeIntervalSince1970: 1_800),
            updatedAt: Date(timeIntervalSince1970: 1_800),
            isArchived: isArchived
        )
    }
}
