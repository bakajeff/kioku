import Foundation
@testable import Kioku

actor InMemoryDeckRepository: DeckRepository {
    private var storage: [UUID: Deck]

    init(decks: [Deck] = []) {
        storage = Dictionary(uniqueKeysWithValues: decks.map { ($0.id, $0) })
    }

    func save(_ deck: Deck) {
        storage[deck.id] = deck
    }

    func deck(id: UUID) -> Deck? {
        storage[id]
    }

    func allDecks() -> [Deck] {
        Array(storage.values)
    }

    func delete(id: UUID) {
        storage[id] = nil
    }
}
