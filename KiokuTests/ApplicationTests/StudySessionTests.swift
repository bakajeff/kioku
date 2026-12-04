import Foundation
import Testing
@testable import Kioku

struct StudySessionTests {
    @Test func startsEmptySession() async throws {
        let dependencies = makeDependencies(cards: [])
        let session = StudySession(
            buildStudyQueue: dependencies.buildStudyQueue,
            reviewCard: dependencies.reviewCard,
            clock: dependencies.clock
        )

        let state = try await session.start()

        #expect(state.currentCard == nil)
        #expect(state.reviewedCount == 0)
        #expect(state.totalCount == 0)
        #expect(state.isEmpty)
        #expect(!state.isFinished)
    }

    @Test func startsSessionWithAvailableCards() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let card = makeDueCard(idValue: 1, deckID: UUID(), now: now)
        let dependencies = makeDependencies(cards: [card], now: now)
        let session = StudySession(
            buildStudyQueue: dependencies.buildStudyQueue,
            reviewCard: dependencies.reviewCard,
            clock: dependencies.clock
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
            reviewCard: dependencies.reviewCard,
            clock: dependencies.clock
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
            reviewCard: dependencies.reviewCard,
            clock: dependencies.clock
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
            reviewCard: dependencies.reviewCard,
            clock: dependencies.clock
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
            reviewCard: dependencies.reviewCard,
            clock: dependencies.clock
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
            reviewCard: dependencies.reviewCard,
            clock: dependencies.clock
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
            clock: dependencies.clock,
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
            reviewCard: dependencies.reviewCard,
            clock: dependencies.clock
        )
        _ = try await session.start()

        _ = try await session.answer(.good)
        _ = try await session.answer(.good)

        #expect(await dependencies.cardRepository.allCardsCallCount == 1)
        #expect(await dependencies.cardRepository.cardsByDeckCallCount == 0)
    }

    @Test func schedulesAgainCardForRelearningAndWaitsUntilDue() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let nextReviewDate = now.addingTimeInterval(300)
        let clock = MutableStudyClock(now: now)
        let card = makeDueCard(idValue: 1, deckID: UUID(), now: now)
        let dependencies = makeDependencies(
            cards: [card],
            now: now,
            schedulingEngine: ShortTermStudySessionSchedulingEngine(nextReviewDate: nextReviewDate),
            clock: clock
        )
        let session = StudySession(
            buildStudyQueue: dependencies.buildStudyQueue,
            reviewCard: dependencies.reviewCard,
            clock: dependencies.clock
        )
        _ = try await session.start()

        let waitingState = try await session.answer(.again)

        #expect(waitingState.currentCard == nil)
        #expect(waitingState.reviewedCount == 1)
        #expect(waitingState.totalCount == 1)
        #expect(waitingState.scheduledCardCount == 1)
        #expect(waitingState.nextReviewDate == nextReviewDate)
        #expect(waitingState.isWaiting)
        #expect(!waitingState.isFinished)

        clock.advance(to: nextReviewDate)
        let resumedState = await session.refresh()

        #expect(resumedState.currentCard?.id == card.id)
        #expect(resumedState.currentCard?.scheduling.learningState == .relearning)
        #expect(resumedState.scheduledCardCount == 0)
        #expect(resumedState.nextReviewDate == nil)
        #expect(!resumedState.isWaiting)
        #expect(!resumedState.isFinished)
    }

    @Test func usesResultingLearningStateRatherThanSelectedRatingToScheduleRepeat() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let nextReviewDate = now.addingTimeInterval(600)
        let card = makeDueCard(idValue: 1, deckID: UUID(), now: now)
        let dependencies = makeDependencies(
            cards: [card],
            now: now,
            schedulingEngine: ShortTermStudySessionSchedulingEngine(nextReviewDate: nextReviewDate)
        )
        let session = StudySession(
            buildStudyQueue: dependencies.buildStudyQueue,
            reviewCard: dependencies.reviewCard,
            clock: dependencies.clock
        )
        _ = try await session.start()

        let state = try await session.answer(.hard)

        #expect(state.isWaiting)
        #expect(state.nextReviewDate == nextReviewDate)
    }

    @Test func appendsImmediatelyDueLearningCardAfterRemainingCards() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let firstCard = makeDueCard(idValue: 1, deckID: UUID(), now: now)
        let secondCard = makeDueCard(idValue: 2, deckID: UUID(), now: now)
        let dependencies = makeDependencies(
            cards: [firstCard, secondCard],
            now: now,
            schedulingEngine: ShortTermStudySessionSchedulingEngine(nextReviewDate: now)
        )
        let session = StudySession(
            buildStudyQueue: dependencies.buildStudyQueue,
            reviewCard: dependencies.reviewCard,
            clock: dependencies.clock
        )
        _ = try await session.start()

        let secondState = try await session.answer(.again)
        let repeatedState = try await session.answer(.again)

        #expect(secondState.currentCard?.id == secondCard.id)
        #expect(repeatedState.currentCard?.id == firstCard.id)
        #expect(repeatedState.reviewedCount == 2)
        #expect(repeatedState.totalCount == 2)
    }

    @Test func rejectsAnswerWhileAnotherIsBeingSaved() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let card = makeDueCard(idValue: 1, deckID: UUID(), now: now)
        let cardRepository = BlockingCardRepository(card: card)
        let reviewHistoryRepository = InMemoryReviewHistoryRepository()
        let clock = FixedClock(now: now)
        let session = StudySession(
            buildStudyQueue: BuildStudyQueue(
                deckRepository: InMemoryDeckRepository(),
                cardRepository: cardRepository,
                clock: clock
            ),
            reviewCard: ReviewCard(
                cardRepository: cardRepository,
                reviewTransaction: InMemoryReviewTransaction(
                    cardRepository: cardRepository,
                    reviewHistoryRepository: reviewHistoryRepository
                ),
                schedulingEngine: StudySessionSchedulingEngine(),
                clock: clock,
                uuidGenerator: FixedUUIDGenerator(uuid: UUID(uuidString: "00000000-0000-0000-0000-000000000999")!)
            ),
            clock: clock
        )
        _ = try await session.start()

        let firstAnswer = Task {
            try await session.answer(.good)
        }
        await cardRepository.waitUntilCardLookupStarts()

        await #expect(throws: DomainError.reviewAlreadyInProgress) {
            try await session.answer(.easy)
        }

        await cardRepository.finishCardLookup()
        _ = try await firstAnswer.value

        #expect(await reviewHistoryRepository.reviews(cardID: card.id).count == 1)
    }

    private func makeDependencies(
        decks: [Deck] = [],
        cards: [Card],
        now: Date = Date(timeIntervalSince1970: 10_000),
        schedulingEngine: any SchedulingEngine = StudySessionSchedulingEngine(),
        clock: (any Clock)? = nil
    ) -> StudySessionDependencies {
        let clock = clock ?? FixedClock(now: now)
        let cardRepository = CountingCardRepository(cards: cards)
        let reviewHistoryRepository = InMemoryReviewHistoryRepository()
        let buildStudyQueue = BuildStudyQueue(
            deckRepository: InMemoryDeckRepository(decks: decks),
            cardRepository: cardRepository,
            clock: clock
        )
        let reviewCard = ReviewCard(
            cardRepository: cardRepository,
            reviewTransaction: InMemoryReviewTransaction(
                cardRepository: cardRepository,
                reviewHistoryRepository: reviewHistoryRepository
            ),
            schedulingEngine: schedulingEngine,
            clock: clock,
            uuidGenerator: FixedUUIDGenerator(uuid: UUID(uuidString: "00000000-0000-0000-0000-000000000999")!)
        )

        return StudySessionDependencies(
            buildStudyQueue: buildStudyQueue,
            reviewCard: reviewCard,
            clock: clock,
            cardRepository: cardRepository,
            reviewHistoryRepository: reviewHistoryRepository
        )
    }

    private func makeDueCard(idValue: Int, deckID: UUID, now: Date) -> Card {
        makeCard(
            idValue: idValue,
            deckID: deckID,
            front: RichText(String(idValue)),
            scheduling: makeSchedulingState(dueDate: now, learningState: .review)
        )
    }
}

private struct StudySessionDependencies {
    let buildStudyQueue: BuildStudyQueue
    let reviewCard: ReviewCard
    let clock: any Clock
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

    func countCards(deckID: UUID, dueBy date: Date?) -> Int {
        storage.values.count { card in
            card.deckID == deckID && date.map { card.scheduling.dueDate <= $0 } ?? true
        }
    }

    func delete(id: UUID) {
        storage[id] = nil
    }
}

private nonisolated struct StudySessionSchedulingEngine: SchedulingEngine {
    func schedule(
        state: SchedulingState,
        rating: ReviewRating,
        reviewedAt: Date
    ) -> SchedulingState {
        makeSchedulingState(
            dueDate: Date(timeIntervalSince1970: 20_000),
            lastReviewDate: reviewedAt,
            stability: state.stability + 1,
            difficulty: state.difficulty + 1,
            learningState: .review
        )
    }
}

private nonisolated struct FailingStudySessionSchedulingEngine: SchedulingEngine {
    func schedule(
        state: SchedulingState,
        rating: ReviewRating,
        reviewedAt: Date
    ) throws -> SchedulingState {
        throw StudySessionSchedulingFailure.failed
    }
}

private enum StudySessionSchedulingFailure: Error {
    case failed
}

private nonisolated struct ShortTermStudySessionSchedulingEngine: SchedulingEngine {
    let nextReviewDate: Date

    func schedule(
        state: SchedulingState,
        rating: ReviewRating,
        reviewedAt: Date
    ) -> SchedulingState {
        makeSchedulingState(
            dueDate: nextReviewDate,
            lastReviewDate: reviewedAt,
            stability: state.stability + 1,
            difficulty: state.difficulty + 1,
            learningState: rating == .again ? .relearning : .learning,
            learningStep: 0
        )
    }
}

private final nonisolated class MutableStudyClock: Clock, @unchecked Sendable {
    private let lock = NSLock()
    private var value: Date

    init(now: Date) {
        value = now
    }

    nonisolated var now: Date {
        lock.withLock { value }
    }

    nonisolated func advance(to date: Date) {
        lock.withLock {
            value = date
        }
    }
}

private actor BlockingCardRepository: CardRepository {
    private var storage: [UUID: Card]
    private var didStartCardLookup = false
    private var lookupStartContinuations: [CheckedContinuation<Void, Never>] = []
    private var lookupFinishContinuation: CheckedContinuation<Void, Never>?

    init(card: Card) {
        storage = [card.id: card]
    }

    func save(_ card: Card) {
        storage[card.id] = card
    }

    /// Only the first lookup waits for `finishCardLookup()`, so a second review never hangs.
    func card(id: UUID) async -> Card? {
        guard !didStartCardLookup else {
            return storage[id]
        }

        didStartCardLookup = true
        lookupStartContinuations.forEach { $0.resume() }
        lookupStartContinuations.removeAll()

        await withCheckedContinuation { continuation in
            lookupFinishContinuation = continuation
        }

        return storage[id]
    }

    func allCards() -> [Card] {
        Array(storage.values)
    }

    func cards(deckID: UUID) -> [Card] {
        storage.values.filter { $0.deckID == deckID }
    }

    func countCards(deckID: UUID, dueBy date: Date?) -> Int {
        storage.values.count { card in
            card.deckID == deckID && date.map { card.scheduling.dueDate <= $0 } ?? true
        }
    }

    func delete(id: UUID) {
        storage[id] = nil
    }

    func waitUntilCardLookupStarts() async {
        if didStartCardLookup {
            return
        }

        await withCheckedContinuation { continuation in
            lookupStartContinuations.append(continuation)
        }
    }

    func finishCardLookup() {
        lookupFinishContinuation?.resume()
        lookupFinishContinuation = nil
    }
}
