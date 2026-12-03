import Foundation
import Testing
@testable import Kioku

struct ReviewCardTests {
    @Test func reviewsExistingCard() async throws {
        let existingScheduling = makeSchedulingState(dueDate: Date(timeIntervalSince1970: 1_000))
        let resultingScheduling = makeSchedulingState(
            dueDate: Date(timeIntervalSince1970: 20_000),
            lastReviewDate: Date(timeIntervalSince1970: 9_000),
            stability: 5,
            difficulty: 4,
            learningState: .review
        )
        let card = makeCard(idValue: 1, deckID: makeDeck(idValue: 1, name: "Japanese").id, front: "Front", scheduling: existingScheduling)
        let cardRepository = InMemoryCardRepository(cards: [card])
        let reviewHistoryRepository = InMemoryReviewHistoryRepository()
        let scheduler = RecordingSchedulingEngine(result: SchedulingResult(state: resultingScheduling))
        let reviewedAt = Date(timeIntervalSince1970: 9_000)
        let reviewID = UUID(uuidString: "00000000-0000-0000-0000-000000000999")!
        let reviewCard = ReviewCard(
            cardRepository: cardRepository,
            reviewTransaction: InMemoryReviewTransaction(
                cardRepository: cardRepository,
                reviewHistoryRepository: reviewHistoryRepository
            ),
            schedulingEngine: scheduler,
            clock: FixedClock(now: reviewedAt),
            uuidGenerator: FixedUUIDGenerator(uuid: reviewID)
        )

        let updatedCard = try await reviewCard(cardID: card.id, rating: .good)

        #expect(updatedCard.id == card.id)
        #expect(updatedCard.deckID == card.deckID)
        #expect(updatedCard.front == card.front)
        #expect(updatedCard.back == card.back)
        #expect(updatedCard.createdAt == card.createdAt)
        #expect(updatedCard.updatedAt == card.updatedAt)
        #expect(updatedCard.scheduling == resultingScheduling)
        #expect(await cardRepository.card(id: card.id) == updatedCard)
    }

    @Test func failsWhenCardDoesNotExist() async throws {
        let scheduler = RecordingSchedulingEngine(result: SchedulingResult(state: makeSchedulingState()))
        let cardRepository = InMemoryCardRepository()
        let reviewHistoryRepository = InMemoryReviewHistoryRepository()
        let reviewCard = ReviewCard(
            cardRepository: cardRepository,
            reviewTransaction: InMemoryReviewTransaction(
                cardRepository: cardRepository,
                reviewHistoryRepository: reviewHistoryRepository
            ),
            schedulingEngine: scheduler,
            clock: FixedClock(now: Date(timeIntervalSince1970: 9_000)),
            uuidGenerator: FixedUUIDGenerator(uuid: UUID())
        )

        await #expect(throws: DomainError.cardNotFound) {
            try await reviewCard(cardID: UUID(), rating: .good)
        }
        #expect(scheduler.calls.isEmpty)
    }

    @Test func createsReviewHistory() async throws {
        let previousScheduling = makeSchedulingState(dueDate: Date(timeIntervalSince1970: 1_000))
        let resultingScheduling = makeSchedulingState(
            dueDate: Date(timeIntervalSince1970: 20_000),
            lastReviewDate: Date(timeIntervalSince1970: 9_000)
        )
        let card = makeCard(idValue: 1, deckID: UUID(), front: "Front", scheduling: previousScheduling)
        let cardRepository = InMemoryCardRepository(cards: [card])
        let reviewHistoryRepository = InMemoryReviewHistoryRepository()
        let reviewedAt = Date(timeIntervalSince1970: 9_000)
        let reviewID = UUID(uuidString: "00000000-0000-0000-0000-000000000111")!
        let reviewCard = ReviewCard(
            cardRepository: cardRepository,
            reviewTransaction: InMemoryReviewTransaction(
                cardRepository: cardRepository,
                reviewHistoryRepository: reviewHistoryRepository
            ),
            schedulingEngine: RecordingSchedulingEngine(result: SchedulingResult(state: resultingScheduling)),
            clock: FixedClock(now: reviewedAt),
            uuidGenerator: FixedUUIDGenerator(uuid: reviewID)
        )

        _ = try await reviewCard(cardID: card.id, rating: .hard)

        let reviews = await reviewHistoryRepository.reviews(cardID: card.id)
        #expect(reviews == [
            Review(
                id: reviewID,
                cardID: card.id,
                reviewedAt: reviewedAt,
                rating: .hard,
                previousScheduling: previousScheduling,
                resultingScheduling: resultingScheduling
            )
        ])
    }

    @Test func passesCurrentSchedulingRatingAndClockDateToScheduler() async throws {
        let scheduling = makeSchedulingState(dueDate: Date(timeIntervalSince1970: 1_000))
        let card = makeCard(idValue: 1, deckID: UUID(), front: "Front", scheduling: scheduling)
        let cardRepository = InMemoryCardRepository(cards: [card])
        let reviewHistoryRepository = InMemoryReviewHistoryRepository()
        let scheduler = RecordingSchedulingEngine(result: SchedulingResult(state: makeSchedulingState()))
        let reviewedAt = Date(timeIntervalSince1970: 9_000)
        let reviewCard = ReviewCard(
            cardRepository: cardRepository,
            reviewTransaction: InMemoryReviewTransaction(
                cardRepository: cardRepository,
                reviewHistoryRepository: reviewHistoryRepository
            ),
            schedulingEngine: scheduler,
            clock: FixedClock(now: reviewedAt),
            uuidGenerator: FixedUUIDGenerator(uuid: UUID())
        )

        _ = try await reviewCard(cardID: card.id, rating: .easy)

        #expect(scheduler.calls == [
            SchedulingCall(state: scheduling, rating: .easy, reviewedAt: reviewedAt)
        ])
    }

    @Test func translatesSchedulerFailureToDomainError() async throws {
        let card = makeCard(idValue: 1, deckID: UUID(), front: "Front")
        let cardRepository = InMemoryCardRepository(cards: [card])
        let reviewHistoryRepository = InMemoryReviewHistoryRepository()
        let reviewCard = ReviewCard(
            cardRepository: cardRepository,
            reviewTransaction: InMemoryReviewTransaction(
                cardRepository: cardRepository,
                reviewHistoryRepository: reviewHistoryRepository
            ),
            schedulingEngine: FailingSchedulingEngine(),
            clock: FixedClock(now: Date(timeIntervalSince1970: 9_000)),
            uuidGenerator: FixedUUIDGenerator(uuid: UUID())
        )

        await #expect(throws: DomainError.schedulingFailed) {
            try await reviewCard(cardID: card.id, rating: .again)
        }
        #expect(await reviewHistoryRepository.reviews(cardID: card.id).isEmpty)
    }

    @Test func leavesCardUnchangedWhenTransactionFails() async throws {
        let originalScheduling = makeSchedulingState(dueDate: Date(timeIntervalSince1970: 1_000))
        let resultingScheduling = makeSchedulingState(dueDate: Date(timeIntervalSince1970: 20_000))
        let card = makeCard(idValue: 1, deckID: UUID(), front: "Front", scheduling: originalScheduling)
        let cardRepository = InMemoryCardRepository(cards: [card])
        let reviewCard = ReviewCard(
            cardRepository: cardRepository,
            reviewTransaction: FailingReviewTransaction(),
            schedulingEngine: RecordingSchedulingEngine(result: SchedulingResult(state: resultingScheduling)),
            clock: FixedClock(now: Date(timeIntervalSince1970: 9_000)),
            uuidGenerator: FixedUUIDGenerator(uuid: UUID())
        )

        await #expect(throws: ReviewHistoryFailure.saveFailed) {
            try await reviewCard(cardID: card.id, rating: .good)
        }
        #expect(await cardRepository.card(id: card.id) == card)
    }

    @Test func rejectsConcurrentReviewsForSameCard() async throws {
        let card = makeCard(idValue: 1, deckID: UUID(), front: "Front")
        let cardRepository = BlockingCardRepository(card: card)
        let reviewHistoryRepository = InMemoryReviewHistoryRepository()
        let reviewCard = ReviewCard(
            cardRepository: cardRepository,
            reviewTransaction: InMemoryReviewTransaction(
                cardRepository: cardRepository,
                reviewHistoryRepository: reviewHistoryRepository
            ),
            schedulingEngine: RecordingSchedulingEngine(result: SchedulingResult(state: makeSchedulingState())),
            clock: FixedClock(now: Date(timeIntervalSince1970: 9_000)),
            uuidGenerator: FixedUUIDGenerator(uuid: UUID(uuidString: "00000000-0000-0000-0000-000000000999")!)
        )

        let firstReviewTask = Task {
            try await reviewCard(cardID: card.id, rating: .good)
        }
        await cardRepository.waitUntilCardLookupStarts()

        await #expect(throws: DomainError.reviewAlreadyInProgress) {
            try await reviewCard(cardID: card.id, rating: .easy)
        }

        await cardRepository.finishCardLookup()
        _ = try await firstReviewTask.value

        #expect(await reviewHistoryRepository.reviews(cardID: card.id).count == 1)
    }
}

private struct SchedulingCall: Equatable, Sendable {
    let state: SchedulingState
    let rating: ReviewRating
    let reviewedAt: Date
}

private final nonisolated class RecordingSchedulingEngine: SchedulingEngine, @unchecked Sendable {
    private var recordedCalls: [SchedulingCall] = []
    private let result: SchedulingResult
    private let lock = NSLock()

    init(result: SchedulingResult) {
        self.result = result
    }

    var calls: [SchedulingCall] {
        lock.withLock {
            recordedCalls
        }
    }

    func schedule(
        state: SchedulingState,
        rating: ReviewRating,
        reviewedAt: Date
    ) -> SchedulingResult {
        lock.withLock {
            recordedCalls.append(SchedulingCall(state: state, rating: rating, reviewedAt: reviewedAt))
        }
        return result
    }
}

private nonisolated struct FailingSchedulingEngine: SchedulingEngine {
    func schedule(
        state: SchedulingState,
        rating: ReviewRating,
        reviewedAt: Date
    ) throws -> SchedulingResult {
        throw SchedulingFailure.failed
    }
}

private enum SchedulingFailure: Error {
    case failed
}

private struct FailingReviewTransaction: ReviewTransaction {
    func commit(card: Card, review: Review) throws {
        throw ReviewHistoryFailure.saveFailed
    }
}

private enum ReviewHistoryFailure: Error {
    case saveFailed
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

    func card(id: UUID) async -> Card? {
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
