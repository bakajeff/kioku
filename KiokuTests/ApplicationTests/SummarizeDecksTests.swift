import Foundation
import Testing
@testable import Kioku

struct SummarizeDecksTests {
    private let now = Date(timeIntervalSince1970: 10_000)

    @Test func summarizesEachDeckWithCards() async throws {
        let firstDeckID = UUID()
        let secondDeckID = UUID()
        let summarizeDecks = SummarizeDecks(
            cardRepository: InMemoryCardRepository(cards: [
                makeCard(idValue: 1, deckID: firstDeckID, front: "Due", scheduling: makeSchedulingState(dueDate: now)),
                makeCard(idValue: 2, deckID: firstDeckID, front: "Future", scheduling: makeSchedulingState(dueDate: now.addingTimeInterval(1))),
                makeCard(idValue: 3, deckID: secondDeckID, front: "Due", scheduling: makeSchedulingState(dueDate: now))
            ]),
            clock: FixedClock(now: now)
        )

        let summaries = try await summarizeDecks()

        #expect(summaries == [
            firstDeckID: DeckSummary(totalCards: 2, cardsAvailableToStudy: 1),
            secondDeckID: DeckSummary(totalCards: 1, cardsAvailableToStudy: 1)
        ])
    }

    @Test func omitsDecksWithoutCards() async throws {
        let summarizeDecks = SummarizeDecks(
            cardRepository: InMemoryCardRepository(),
            clock: FixedClock(now: now)
        )

        let summaries = try await summarizeDecks()

        #expect(summaries.isEmpty)
    }

    @Test func summarizesLoadedCardsAtClockDate() {
        let deckID = UUID()
        let summarizeDecks = SummarizeDecks(
            cardRepository: InMemoryCardRepository(),
            clock: FixedClock(now: now)
        )

        let summary = summarizeDecks(cards: [
            makeCard(idValue: 1, deckID: deckID, front: "Due", scheduling: makeSchedulingState(dueDate: now)),
            makeCard(idValue: 2, deckID: deckID, front: "Future", scheduling: makeSchedulingState(dueDate: now.addingTimeInterval(1)))
        ])

        #expect(summary == DeckSummary(totalCards: 2, cardsAvailableToStudy: 1))
    }
}
