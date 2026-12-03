import Foundation

struct SummarizeDecks: Sendable {
    private let cardRepository: any CardRepository
    private let clock: any Clock

    init(cardRepository: any CardRepository, clock: any Clock) {
        self.cardRepository = cardRepository
        self.clock = clock
    }

    /// Summarizes the given decks by counting their cards in the store, without loading them.
    func callAsFunction(deckIDs: [UUID]) async throws -> [UUID: DeckSummary] {
        let now = clock.now
        var summaries: [UUID: DeckSummary] = [:]

        for deckID in deckIDs {
            summaries[deckID] = DeckSummary(
                totalCards: try await cardRepository.countCards(deckID: deckID, dueBy: nil),
                cardsAvailableToStudy: try await cardRepository.countCards(deckID: deckID, dueBy: now)
            )
        }

        return summaries
    }

    /// Summarizes cards that were already loaded by the caller.
    func callAsFunction(cards: [Card]) -> DeckSummary {
        DeckSummary(cards: cards, now: clock.now)
    }
}
