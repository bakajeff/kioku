#if DEBUG
import Foundation

actor InMemoryCardRepository: CardRepository {
    private var storage: [UUID: Card]

    init(cards: [Card] = []) {
        storage = Dictionary(uniqueKeysWithValues: cards.map { ($0.id, $0) })
    }

    func save(_ card: Card) {
        storage[card.id] = card
    }

    func card(id: UUID) -> Card? {
        storage[id]
    }

    func allCards() -> [Card] {
        Array(storage.values)
    }

    func cards(deckID: UUID) -> [Card] {
        storage.values.filter { $0.deckID == deckID }
    }

    func countCards(deckID: UUID, dueBy date: Date?) -> Int {
        let builder = StudyQueueBuilder()
        return storage.values.count { card in
            card.deckID == deckID && date.map { builder.isDue(card, now: $0) } ?? true
        }
    }

    func delete(id: UUID) {
        storage[id] = nil
    }
}
#endif
