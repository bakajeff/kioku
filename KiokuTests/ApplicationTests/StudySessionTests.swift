import Foundation
import Testing
@testable import Kioku

struct StudySessionTests {
    @Test func startsEmptySession() async throws {
        let dependencies = makeDependencies(cards: [])
        let session = StudySession(
            buildStudyQueue: dependencies.buildStudyQueue,
            reviewCard: dependencies.reviewCard
        )

        let state = try await session.start()

        #expect(state.currentCard == nil)
        #expect(state.reviewedCount == 0)
        #expect(state.totalCount == 0)
        #expect(state.isFinished)
    }

    @Test func startsSessionWithAvailableCards() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let card = makeDueCard(idValue: 1, deckID: UUID(), now: now)
        let dependencies = makeDependencies(cards: [card], now: now)
        let session = StudySession(
            buildStudyQueue: dependencies.buildStudyQueue,
            reviewCard: dependencies.reviewCard
        )

        let state = try await session.start()

        #expect(state.currentCard == card)
        #expect(state.reviewedCount == 0)
        #expect(state.totalCount == 1)
        #expect(!state.isFinished)
    }

    @Test func advancesToNextCardAfterSuccessfulReview() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let firstCard = makeDueCard(idValue: 1, deckID: UUID(), now: now)
        let secondCard = makeDueCard(idValue: 2, deckID: UUID(), now: now)
        let dependencies = makeDependencies(cards: [firstCard, secondCard], now: now)
        let session = StudySession(
            buildStudyQueue: dependencies.buildStudyQueue,
            reviewCard: dependencies.reviewCard
        )
        _ = try await session.start()

        let state = try await session.answer(.good)

        #expect(state.currentCard == secondCard)
        #expect(state.reviewedCount == 1)
        #expect(state.totalCount == 2)
        #expect(!state.isFinished)
        #expect(await dependencies.reviewHistoryRepository.reviews(cardID: firstCard.id).count == 1)
    }

    @Test func finishesAfterLastCardIsReviewed() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let card = makeDueCard(idValue: 1, deckID: UUID(), now: now)
        let dependencies = makeDependencies(cards: [card], now: now)
        let session = StudySession(
            buildStudyQueue: dependencies.buildStudyQueue,
            reviewCard: dependencies.reviewCard
        )
        _ = try await session.start()

        let state = try await session.answer(.easy)

        #expect(state.currentCard == nil)
        #expect(state.reviewedCount == 1)
        #expect(state.totalCount == 1)
        #expect(state.isFinished)
    }

    @Test func rejectsAnswerWhenSessionFinished() async throws {
        let dependencies = makeDependencies(cards: [])
        let session = StudySession(
            buildStudyQueue: dependencies.buildStudyQueue,
            reviewCard: dependencies.reviewCard
        )
        _ = try await session.start()

        await #expect(throws: DomainError.studySessionFinished) {
            try await session.answer(.good)
        }
    }

    @Test func doesNotAdvanceWhenReviewFails() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let card = makeDueCard(idValue: 1, deckID: UUID(), now: now)
        let dependencies = makeDependencies(
            cards: [card],
            now: now,
            schedulingEngine: FailingStudySessionSchedulingEngine()
        )
        let session = StudySession(
            buildStudyQueue: dependencies.buildStudyQueue,
            reviewCard: dependencies.reviewCard
        )
        _ = try await session.start()

        await #expect(throws: DomainError.schedulingFailed) {
            try await session.answer(.again)
        }
        let state = await session.state
        #expect(state.currentCard == card)
        #expect(state.reviewedCount == 0)
        #expect(state.totalCount == 1)
        #expect(!state.isFinished)
    }

    @Test func preservesQueueOrderDuringSession() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let firstCard = makeDueCard(idValue: 1, deckID: UUID(), now: now)
        let secondCard = makeDueCard(idValue: 2, deckID: UUID(), now: now)
        let thirdCard = makeDueCard(idValue: 3, deckID: UUID(), now: now)
        let dependencies = makeDependencies(cards: [thirdCard, secondCard, firstCard], now: now)
        let session = StudySession(
            buildStudyQueue: dependencies.buildStudyQueue,
            reviewCard: dependencies.reviewCard
        )

        let startState = try await session.start()
        let secondState = try await session.answer(.good)
        let thirdState = try await session.answer(.good)

        #expect(startState.currentCard == firstCard)
        #expect(secondState.currentCard == secondCard)
        #expect(thirdState.currentCard == thirdCard)
    }

    @Test func usesDeckFilteredQueue() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let otherDeck = makeDeck(idValue: 2, name: "Spanish")
        let card = makeDueCard(idValue: 1, deckID: deck.id, now: now)
        let otherCard = makeDueCard(idValue: 2, deckID: otherDeck.id, now: now)
        let dependencies = makeDependencies(
            decks: [deck, otherDeck],
            cards: [otherCard, card],
            now: now
        )
        let session = StudySession(
            buildStudyQueue: dependencies.buildStudyQueue,
            reviewCard: dependencies.reviewCard,
            deckID: deck.id
        )

        let state = try await session.start()

        #expect(state.currentCard == card)
        #expect(state.totalCount == 1)
    }

    @Test func doesNotRebuildQueueAfterStart() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let firstCard = makeDueCard(idValue: 1, deckID: UUID(), now: now)
        let secondCard = makeDueCard(idValue: 2, deckID: UUID(), now: now)
        let dependencies = makeDependencies(cards: [firstCard, secondCard], now: now)
        let session = StudySession(
            buildStudyQueue: dependencies.buildStudyQueue,
            reviewCard: dependencies.reviewCard
        )
        _ = try await session.start()

        _ = try await session.answer(.good)
        _ = try await session.answer(.good)

        #expect(await dependencies.cardRepository.allCardsCallCount == 1)
        #expect(await dependencies.cardRepository.cardsByDeckCallCount == 0)
    }

    private func makeDependencies(
        decks: [Deck] = [],
        cards: [Card],
        now: Date = Date(timeIntervalSince1970: 10_000),
        schedulingEngine: any SchedulingEngine = StudySessionSchedulingEngine()
    ) -> StudySessionDependencies {
        let cardRepository = CountingCardRepository(cards: cards)
        let reviewHistoryRepository = InMemoryReviewHistoryRepository()
        let buildStudyQueue = BuildStudyQueue(
            deckRepository: InMemoryDeckRepository(decks: decks),
            cardRepository: cardRepository,
            clock: FixedClock(now: now)
        )
        let reviewCard = ReviewCard(
            cardRepository: cardRepository,
            reviewTransaction: InMemoryReviewTransaction(
                cardRepository: cardRepository,
                reviewHistoryRepository: reviewHistoryRepository
            ),
            schedulingEngine: schedulingEngine,
            clock: FixedClock(now: now),
            uuidGenerator: FixedUUIDGenerator(uuid: UUID(uuidString: "00000000-0000-0000-0000-000000000999")!)
        )

        return StudySessionDependencies(
            buildStudyQueue: buildStudyQueue,
            reviewCard: reviewCard,
            cardRepository: cardRepository,
            reviewHistoryRepository: reviewHistoryRepository
        )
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

private struct StudySessionDependencies {
    let buildStudyQueue: BuildStudyQueue
    let reviewCard: ReviewCard
    let cardRepository: CountingCardRepository
    let reviewHistoryRepository: InMemoryReviewHistoryRepository
}

private actor CountingCardRepository: CardRepository {
    private var storage: [UUID: Card]
    private(set) var allCardsCallCount = 0
    private(set) var cardsByDeckCallCount = 0

    init(cards: [Card]) {
        storage = Dictionary(uniqueKeysWithValues: cards.map { ($0.id, $0) })
    }

    func save(_ card: Card) {
        storage[card.id] = card
    }

    func card(id: UUID) -> Card? {
        storage[id]
    }

    func allCards() -> [Card] {
        allCardsCallCount += 1
        return Array(storage.values)
    }

    func cards(deckID: UUID) -> [Card] {
        cardsByDeckCallCount += 1
        return storage.values.filter { $0.deckID == deckID }
    }

    func delete(id: UUID) {
        storage[id] = nil
    }
}

private struct StudySessionSchedulingEngine: SchedulingEngine {
    func schedule(
        state: SchedulingState,
        rating: ReviewRating,
        reviewedAt: Date
    ) -> SchedulingResult {
        SchedulingResult(
            state: makeSchedulingState(
                dueDate: Date(timeIntervalSince1970: 20_000),
                lastReviewDate: reviewedAt,
                stability: state.stability + 1,
                difficulty: state.difficulty + 1,
                learningState: .review
            )
        )
    }
}

private struct FailingStudySessionSchedulingEngine: SchedulingEngine {
    func schedule(
        state: SchedulingState,
        rating: ReviewRating,
        reviewedAt: Date
    ) throws -> SchedulingResult {
        throw StudySessionSchedulingFailure.failed
    }
}

private enum StudySessionSchedulingFailure: Error {
    case failed
}
