import Foundation
import Testing
@testable import Kioku

struct StudyQueueBuilderTests {
    @Test func includesEligibleCards() {
        let now = Date(timeIntervalSince1970: 10_000)
        let dueCard = makeCard(
            idValue: 1,
            deckID: UUID(),
            front: "Due",
            scheduling: makeSchedulingState(dueDate: now)
        )

        let queue = StudyQueueBuilder().build(from: [dueCard], now: now)

        #expect(queue == [dueCard])
    }

    @Test func excludesCardsThatAreNotDueYet() {
        let now = Date(timeIntervalSince1970: 10_000)
        let futureCard = makeCard(
            idValue: 1,
            deckID: UUID(),
            front: "Future",
            scheduling: makeSchedulingState(dueDate: Date(timeIntervalSince1970: 10_001))
        )

        let queue = StudyQueueBuilder().build(from: [futureCard], now: now)

        #expect(queue.isEmpty)
    }

    @Test func returnsEmptyQueueWhenThereAreNoEligibleCards() {
        let queue = StudyQueueBuilder().build(from: [], now: Date(timeIntervalSince1970: 10_000))

        #expect(queue.isEmpty)
    }

    @Test func prioritizesLearningState() {
        let now = Date(timeIntervalSince1970: 10_000)
        let newCard = makeDueCard(idValue: 1, front: "New", learningState: .new, now: now)
        let reviewCard = makeDueCard(idValue: 2, front: "Review", learningState: .review, now: now)
        let relearningCard = makeDueCard(idValue: 3, front: "Relearning", learningState: .relearning, now: now)
        let learningCard = makeDueCard(idValue: 4, front: "Learning", learningState: .learning, now: now)

        let queue = StudyQueueBuilder().build(
            from: [newCard, reviewCard, relearningCard, learningCard],
            now: now
        )

        #expect(queue == [learningCard, relearningCard, reviewCard, newCard])
    }

    @Test func sortsDeterministicallyWithinState() {
        let now = Date(timeIntervalSince1970: 10_000)
        let latestDue = makeCard(
            idValue: 1,
            deckID: UUID(),
            front: "A",
            createdAt: Date(timeIntervalSince1970: 1_000),
            scheduling: makeSchedulingState(dueDate: Date(timeIntervalSince1970: 9_000), learningState: .review)
        )
        let olderCreated = makeCard(
            idValue: 2,
            deckID: UUID(),
            front: "B",
            createdAt: Date(timeIntervalSince1970: 500),
            scheduling: makeSchedulingState(dueDate: Date(timeIntervalSince1970: 8_000), learningState: .review)
        )
        let newerCreated = makeCard(
            idValue: 3,
            deckID: UUID(),
            front: "A",
            createdAt: Date(timeIntervalSince1970: 600),
            scheduling: makeSchedulingState(dueDate: Date(timeIntervalSince1970: 8_000), learningState: .review)
        )
        let alphabeticallyFirst = makeCard(
            idValue: 4,
            deckID: UUID(),
            front: "A",
            createdAt: Date(timeIntervalSince1970: 500),
            scheduling: makeSchedulingState(dueDate: Date(timeIntervalSince1970: 8_000), learningState: .review)
        )

        let queue = StudyQueueBuilder().build(
            from: [latestDue, olderCreated, newerCreated, alphabeticallyFirst],
            now: now
        )

        #expect(queue == [alphabeticallyFirst, olderCreated, newerCreated, latestDue])
    }

    @Test func doesNotDependOnInputOrder() {
        let now = Date(timeIntervalSince1970: 10_000)
        let first = makeDueCard(idValue: 1, front: "A", learningState: .review, now: now)
        let second = makeDueCard(idValue: 2, front: "B", learningState: .review, now: now)
        let third = makeDueCard(idValue: 3, front: "C", learningState: .new, now: now)

        let firstQueue = StudyQueueBuilder().build(from: [third, second, first], now: now)
        let secondQueue = StudyQueueBuilder().build(from: [first, third, second], now: now)

        #expect(firstQueue == [first, second, third])
        #expect(secondQueue == [first, second, third])
    }

    private func makeDueCard(
        idValue: Int,
        front: RichText,
        learningState: LearningState,
        now: Date
    ) -> Card {
        makeCard(
            idValue: idValue,
            deckID: UUID(),
            front: front,
            scheduling: makeSchedulingState(dueDate: now, learningState: learningState)
        )
    }
}
