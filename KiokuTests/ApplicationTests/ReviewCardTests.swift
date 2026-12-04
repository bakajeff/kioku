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
        let scheduler = RecordingSchedulingEngine(result: resultingScheduling)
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
        let scheduler = RecordingSchedulingEngine(result: makeSchedulingState())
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
            schedulingEngine: RecordingSchedulingEngine(result: resultingScheduling),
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
        let scheduler = RecordingSchedulingEngine(result: makeSchedulingState())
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
            schedulingEngine: RecordingSchedulingEngine(result: resultingScheduling),
            clock: FixedClock(now: Date(timeIntervalSince1970: 9_000)),
            uuidGenerator: FixedUUIDGenerator(uuid: UUID())
        )

        await #expect(throws: ReviewHistoryFailure.saveFailed) {
            try await reviewCard(cardID: card.id, rating: .good)
        }
        #expect(await cardRepository.card(id: card.id) == card)
    }
}

private struct SchedulingCall: Equatable, Sendable {
    let state: SchedulingState
    let rating: ReviewRating
    let reviewedAt: Date
}

private final nonisolated class RecordingSchedulingEngine: SchedulingEngine, @unchecked Sendable {
    private var recordedCalls: [SchedulingCall] = []
    private let result: SchedulingState
    private let lock = NSLock()

    init(result: SchedulingState) {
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
    ) -> SchedulingState {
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
    ) throws -> SchedulingState {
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
