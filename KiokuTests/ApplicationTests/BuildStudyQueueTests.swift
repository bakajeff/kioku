import Foundation
import Testing
@testable import Kioku

struct BuildStudyQueueTests {
    @Test func returnsEligibleCardsAcrossDecksWhenNoDeckFilterIsProvided() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let firstDeck = makeDeck(idValue: 1, name: "Japanese")
        let secondDeck = makeDeck(idValue: 2, name: "Spanish")
        let firstCard = makeDueCard(idValue: 1, deckID: firstDeck.id, now: now)
        let secondCard = makeDueCard(idValue: 2, deckID: secondDeck.id, now: now)
        let buildStudyQueue = BuildStudyQueue(
            deckRepository: InMemoryDeckRepository(decks: [firstDeck, secondDeck]),
            cardRepository: InMemoryCardRepository(cards: [secondCard, firstCard]),
            clock: FixedClock(now: now)
        )

        let queue = try await buildStudyQueue()

        #expect(queue == [firstCard, secondCard])
    }

    @Test func excludesCardsThatAreNotEligibleAtClockDate() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let dueCard = makeDueCard(idValue: 1, deckID: UUID(), now: now)
        let futureCard = makeCard(
            idValue: 2,
            deckID: UUID(),
            front: "Future",
            scheduling: makeSchedulingState(dueDate: Date(timeIntervalSince1970: 10_001), learningState: .review)
        )
        let buildStudyQueue = BuildStudyQueue(
            deckRepository: InMemoryDeckRepository(),
            cardRepository: InMemoryCardRepository(cards: [futureCard, dueCard]),
            clock: FixedClock(now: now)
        )

        let queue = try await buildStudyQueue()

        #expect(queue == [dueCard])
    }

    @Test func filtersByDeck() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let otherDeck = makeDeck(idValue: 2, name: "Spanish")
        let card = makeDueCard(idValue: 1, deckID: deck.id, now: now)
        let otherCard = makeDueCard(idValue: 2, deckID: otherDeck.id, now: now)
        let buildStudyQueue = BuildStudyQueue(
            deckRepository: InMemoryDeckRepository(decks: [deck, otherDeck]),
            cardRepository: InMemoryCardRepository(cards: [otherCard, card]),
            clock: FixedClock(now: now)
        )

        let queue = try await buildStudyQueue(deckID: deck.id)

        #expect(queue == [card])
    }

    @Test func rejectsMissingDeckFilter() async throws {
        let buildStudyQueue = BuildStudyQueue(
            deckRepository: InMemoryDeckRepository(),
            cardRepository: InMemoryCardRepository(),
            clock: FixedClock(now: Date(timeIntervalSince1970: 10_000))
        )

        await #expect(throws: DomainError.deckNotFound) {
            try await buildStudyQueue(deckID: UUID())
        }
    }

    @Test func returnsEmptyQueue() async throws {
        let buildStudyQueue = BuildStudyQueue(
            deckRepository: InMemoryDeckRepository(),
            cardRepository: InMemoryCardRepository(),
            clock: FixedClock(now: Date(timeIntervalSince1970: 10_000))
        )

        let queue = try await buildStudyQueue()

        #expect(queue.isEmpty)
    }

    @Test func usesInjectedClock() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let cardDueAtClockDate = makeDueCard(idValue: 1, deckID: UUID(), now: now)
        let buildStudyQueue = BuildStudyQueue(
            deckRepository: InMemoryDeckRepository(),
            cardRepository: InMemoryCardRepository(cards: [cardDueAtClockDate]),
            clock: FixedClock(now: now)
        )

        let queue = try await buildStudyQueue()

        #expect(queue == [cardDueAtClockDate])
    }

    @Test func doesNotDependOnRepositoryOrder() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let first = makeDueCard(idValue: 1, deckID: UUID(), now: now)
        let second = makeDueCard(idValue: 2, deckID: UUID(), now: now)
        let buildStudyQueue = BuildStudyQueue(
            deckRepository: InMemoryDeckRepository(),
            cardRepository: InMemoryCardRepository(cards: [second, first]),
            clock: FixedClock(now: now)
        )

        let queue = try await buildStudyQueue()

        #expect(queue == [first, second])
    }

    private func makeDueCard(idValue: Int, deckID: UUID, now: Date) -> Card {
        makeCard(
            idValue: idValue,
            deckID: deckID,
            front: String(idValue),
            scheduling: makeSchedulingState(dueDate: now, learningState: .review)
        )
    }
}
