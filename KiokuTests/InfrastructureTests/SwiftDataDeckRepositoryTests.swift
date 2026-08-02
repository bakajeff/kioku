import Foundation
import SwiftData
import Testing
@testable import Kioku

struct SwiftDataDeckRepositoryTests {
    @Test func insertsDeck() async throws {
        let context = try makeModelContext()
        let repository = SwiftDataDeckRepository(modelContext: context)
        let deck = makeDeck(idValue: 1, name: "Japanese", speechLanguage: .japaneseJapan)

        try await repository.save(deck)

        let savedDeck = try await repository.deck(id: deck.id)
        #expect(savedDeck == deck)
    }

    @Test func readsDeckByID() async throws {
        let context = try makeModelContext()
        let repository = SwiftDataDeckRepository(modelContext: context)
        let deck = makeDeck(idValue: 1, name: "Japanese")
        try await repository.save(deck)

        let savedDeck = try await repository.deck(id: deck.id)

        #expect(savedDeck == deck)
    }

    @Test func listsDecks() async throws {
        let context = try makeModelContext()
        let repository = SwiftDataDeckRepository(modelContext: context)
        let firstDeck = makeDeck(idValue: 1, name: "Japanese")
        let secondDeck = makeDeck(idValue: 2, name: "Spanish")
        try await repository.save(firstDeck)
        try await repository.save(secondDeck)

        let decks = try await repository.allDecks()

        #expect(Set(decks.map(\.id)) == [firstDeck.id, secondDeck.id])
    }

    @Test func updatesExistingRecordWithoutDuplication() async throws {
        let context = try makeModelContext()
        let repository = SwiftDataDeckRepository(modelContext: context)
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let updatedDeck = Deck(
            id: deck.id,
            name: "Japanese Updated",
            speechLanguage: .englishUnitedStates,
            createdAt: deck.createdAt,
            updatedAt: Date(timeIntervalSince1970: 9_000),
            isArchived: false
        )
        try await repository.save(deck)

        try await repository.save(updatedDeck)

        let decks = try await repository.allDecks()
        #expect(decks.count == 1)
        #expect(decks.first == updatedDeck)
    }

    @Test func returnsNilForMissingID() async throws {
        let context = try makeModelContext()
        let repository = SwiftDataDeckRepository(modelContext: context)

        let deck = try await repository.deck(id: UUID())

        #expect(deck == nil)
    }

    @Test func deletesDeckAndDependentCardsAndReviews() async throws {
        let context = try makeModelContext()
        let deckRepository = SwiftDataDeckRepository(modelContext: context)
        let cardRepository = SwiftDataCardRepository(modelContext: context)
        let reviewHistoryRepository = SwiftDataReviewHistoryRepository(modelContext: context)
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let otherDeck = makeDeck(idValue: 2, name: "Spanish")
        let card = makeCard(idValue: 1, deckID: deck.id, front: "Question")
        let otherCard = makeCard(idValue: 2, deckID: otherDeck.id, front: "Other")
        let review = makeReview(idValue: 1, cardID: card.id)
        let otherReview = makeReview(idValue: 2, cardID: otherCard.id)
        try await deckRepository.save(deck)
        try await deckRepository.save(otherDeck)
        try await cardRepository.save(card)
        try await cardRepository.save(otherCard)
        try await reviewHistoryRepository.save(review)
        try await reviewHistoryRepository.save(otherReview)

        try await deckRepository.delete(id: deck.id)

        #expect(try await deckRepository.deck(id: deck.id) == nil)
        #expect(try await cardRepository.card(id: card.id) == nil)
        #expect(try await reviewHistoryRepository.review(id: review.id) == nil)
        #expect(try await deckRepository.deck(id: otherDeck.id) == otherDeck)
        #expect(try await cardRepository.card(id: otherCard.id) == otherCard)
        #expect(try await reviewHistoryRepository.review(id: otherReview.id) == otherReview)
    }

    private func makeModelContext() throws -> ModelContext {
        let container = try ModelContainerFactory.make(isStoredInMemoryOnly: true)
        return ModelContext(container)
    }

    private func makeDeck(
        idValue: Int,
        name: String,
        speechLanguage: SpeechLanguage = .defaultLanguage
    ) -> Deck {
        Deck(
            id: UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", idValue))!,
            name: name,
            speechLanguage: speechLanguage,
            createdAt: Date(timeIntervalSince1970: 1_800),
            updatedAt: Date(timeIntervalSince1970: 3_600),
            isArchived: false
        )
    }
}
