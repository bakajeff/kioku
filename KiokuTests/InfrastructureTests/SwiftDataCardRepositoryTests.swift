import Foundation
import SwiftData
import Testing
@testable import Kioku

struct SwiftDataCardRepositoryTests {
    @Test func insertsCard() async throws {
        let repository = try makeRepository()
        let card = makeCard(idValue: 1, deckID: makeDeck(idValue: 1, name: "Japanese").id, front: "Question")

        try await repository.save(card)

        let savedCard = try await repository.card(id: card.id)
        #expect(savedCard == card)
    }

    @Test func keepsFormattingWhenSaved() async throws {
        let repository = try makeRepository()
        let front = RichText(runs: [.init("猫", formatting: TextFormatting(style: [.bold, .underline], size: .heading, color: .blue))])
        let back = RichText(runs: [.init("A "), .init("cat", formatting: TextFormatting(highlight: .green))])
        let card = makeCard(idValue: 1, deckID: makeDeck(idValue: 1, name: "Japanese").id, front: front, back: back)

        try await repository.save(card)

        #expect(try await repository.card(id: card.id) == card)
    }

    @Test func readsCardByID() async throws {
        let repository = try makeRepository()
        let card = makeCard(idValue: 1, deckID: makeDeck(idValue: 1, name: "Japanese").id, front: "Question")
        try await repository.save(card)

        let savedCard = try await repository.card(id: card.id)

        #expect(savedCard == card)
    }

    @Test func listsCardsByDeckID() async throws {
        let repository = try makeRepository()
        let deckID = makeDeck(idValue: 1, name: "Japanese").id
        let otherDeckID = makeDeck(idValue: 2, name: "Spanish").id
        let firstCard = makeCard(idValue: 1, deckID: deckID, front: "A")
        let secondCard = makeCard(idValue: 2, deckID: deckID, front: "B")
        let otherCard = makeCard(idValue: 3, deckID: otherDeckID, front: "C")
        try await repository.save(firstCard)
        try await repository.save(secondCard)
        try await repository.save(otherCard)

        let cards = try await repository.cards(deckID: deckID)

        #expect(Set(cards.map(\.id)) == [firstCard.id, secondCard.id])
    }

    @Test func listsAllCards() async throws {
        let repository = try makeRepository()
        let firstCard = makeCard(idValue: 1, deckID: makeDeck(idValue: 1, name: "Japanese").id, front: "A")
        let secondCard = makeCard(idValue: 2, deckID: makeDeck(idValue: 2, name: "Spanish").id, front: "B")
        try await repository.save(firstCard)
        try await repository.save(secondCard)

        let cards = try await repository.allCards()

        #expect(Set(cards.map(\.id)) == [firstCard.id, secondCard.id])
    }

    @Test func updatesExistingRecordWithoutDuplication() async throws {
        let repository = try makeRepository()
        let card = makeCard(idValue: 1, deckID: makeDeck(idValue: 1, name: "Japanese").id, front: "Question")
        let updatedCard = Card(
            id: card.id,
            deckID: card.deckID,
            front: "Updated",
            back: "Updated Back",
            createdAt: card.createdAt,
            updatedAt: Date(timeIntervalSince1970: 9_000),
            scheduling: SchedulingState(
                dueDate: Date(timeIntervalSince1970: 10_000),
                lastReviewDate: Date(timeIntervalSince1970: 9_000),
                stability: 6,
                difficulty: 7,
                learningState: .review,
                learningStep: 3,
                reviewCount: 6,
                lapseCount: 2
            )
        )
        try await repository.save(card)

        try await repository.save(updatedCard)

        let cards = try await repository.cards(deckID: card.deckID)
        #expect(cards.count == 1)
        #expect(cards.first == updatedCard)
    }

    @Test func persistsSchedulingState() async throws {
        let repository = try makeRepository()
        let scheduling = SchedulingState(
            dueDate: Date(timeIntervalSince1970: 8_000),
            lastReviewDate: Date(timeIntervalSince1970: 7_000),
            stability: 3.25,
            difficulty: 4.75,
            learningState: .learning,
            learningStep: 2,
            reviewCount: 11,
            lapseCount: 4
        )
        let card = makeCard(
            idValue: 1,
            deckID: makeDeck(idValue: 1, name: "Japanese").id,
            front: "Question",
            scheduling: scheduling
        )

        try await repository.save(card)

        let savedCard = try await repository.card(id: card.id)
        #expect(savedCard?.scheduling == scheduling)
        #expect(savedCard == card)
    }

    @Test func deletesCardByID() async throws {
        let repository = try makeRepository()
        let card = makeCard(idValue: 1, deckID: makeDeck(idValue: 1, name: "Japanese").id, front: "Question")
        try await repository.save(card)

        try await repository.delete(id: card.id)

        let savedCard = try await repository.card(id: card.id)
        #expect(savedCard == nil)
    }

    @Test func deletesCardAndDependentReviews() async throws {
        let container = try ModelContainerFactory.make(isStoredInMemoryOnly: true)
        let context = ModelContext(container)
        let cardRepository = SwiftDataCardRepository(modelContext: context)
        let reviewHistoryRepository = SwiftDataReviewHistoryRepository(modelContext: context)
        let card = makeCard(idValue: 1, deckID: makeDeck(idValue: 1, name: "Japanese").id, front: "Question")
        let otherCard = makeCard(idValue: 2, deckID: card.deckID, front: "Other")
        let review = makeReview(idValue: 1, cardID: card.id)
        let otherReview = makeReview(idValue: 2, cardID: otherCard.id)
        try await cardRepository.save(card)
        try await cardRepository.save(otherCard)
        try await reviewHistoryRepository.save(review)
        try await reviewHistoryRepository.save(otherReview)

        try await cardRepository.delete(id: card.id)

        #expect(try await cardRepository.card(id: card.id) == nil)
        #expect(try await reviewHistoryRepository.reviews(cardID: review.cardID).isEmpty)
        #expect(try await cardRepository.card(id: otherCard.id) == otherCard)
        #expect(try await reviewHistoryRepository.reviews(cardID: otherReview.cardID) == [otherReview])
    }

    @Test func returnsNilForMissingID() async throws {
        let repository = try makeRepository()

        let card = try await repository.card(id: UUID())

        #expect(card == nil)
    }

    @Test func countsCardsWithTheSameDueRuleAsTheStudyQueue() async throws {
        let repository = try makeRepository()
        let deckID = makeDeck(idValue: 1, name: "Japanese").id
        let otherDeckID = makeDeck(idValue: 2, name: "Spanish").id
        let now = Date(timeIntervalSince1970: 5_000)
        let cards = [
            makeCard(idValue: 1, deckID: deckID, front: "Overdue", scheduling: makeSchedulingState(dueDate: now.addingTimeInterval(-1))),
            makeCard(idValue: 2, deckID: deckID, front: "Due now", scheduling: makeSchedulingState(dueDate: now)),
            makeCard(idValue: 3, deckID: deckID, front: "Later", scheduling: makeSchedulingState(dueDate: now.addingTimeInterval(1))),
            makeCard(idValue: 4, deckID: otherDeckID, front: "Other deck", scheduling: makeSchedulingState(dueDate: now)),
        ]
        for card in cards {
            try await repository.save(card)
        }

        let total = try await repository.countCards(deckID: deckID, dueBy: nil)
        let due = try await repository.countCards(deckID: deckID, dueBy: now)

        let deckCards = cards.filter { $0.deckID == deckID }
        #expect(total == deckCards.count)
        #expect(due == StudyQueueBuilder().build(from: deckCards, now: now).count)
        #expect(due == 2)
    }

    private func makeRepository() throws -> SwiftDataCardRepository {
        let container = try ModelContainerFactory.make(isStoredInMemoryOnly: true)
        let context = ModelContext(container)
        return SwiftDataCardRepository(modelContext: context)
    }
}
