import Foundation

struct SummarizeDecks: Sendable {
    private let cardRepository: any CardRepository
    private let clock: any Clock

    init(cardRepository: any CardRepository, clock: any Clock) {
        self.cardRepository = cardRepository
        self.clock = clock
    }

    /// Summarizes every deck that has cards, reading the card store once.
    func callAsFunction() async throws -> [UUID: DeckSummary] {
        let now = clock.now
        let cardsByDeck = Dictionary(grouping: try await cardRepository.allCards(), by: \.deckID)

        return cardsByDeck.mapValues { DeckSummary(cards: $0, now: now) }
    }

    /// Summarizes cards that were already loaded by the caller.
    func callAsFunction(cards: [Card]) -> DeckSummary {
        DeckSummary(cards: cards, now: clock.now)
    }
}
