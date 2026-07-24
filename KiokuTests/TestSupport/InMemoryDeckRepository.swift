import Foundation
@testable import Kioku

actor InMemoryDeckRepository: DeckRepository {
    private var storage: [UUID: Deck]
    private let cardRepository: InMemoryCardRepository?
    private let reviewHistoryRepository: InMemoryReviewHistoryRepository?

    init(
        decks: [Deck] = [],
        cardRepository: InMemoryCardRepository? = nil,
        reviewHistoryRepository: InMemoryReviewHistoryRepository? = nil
    ) {
        storage = Dictionary(uniqueKeysWithValues: decks.map { ($0.id, $0) })
        self.cardRepository = cardRepository
        self.reviewHistoryRepository = reviewHistoryRepository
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

    func delete(id: UUID) async {
        if let cardRepository, let reviewHistoryRepository {
            let cards = await cardRepository.cards(deckID: id)
            for card in cards {
                await reviewHistoryRepository.deleteReviews(cardID: card.id)
                await cardRepository.delete(id: card.id)
            }
        }

        storage[id] = nil
    }
}
