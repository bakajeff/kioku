import Foundation
import Testing
@testable import Kioku

@MainActor
struct CardDetailsViewModelTests {
    @Test func loadsDetailsSuccessfully() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let card = makeCard(idValue: 1, deckID: deck.id, front: "Question")
        let viewModel = makeViewModel(deck: deck, card: card)

        await viewModel.load()

        #expect(viewModel.details?.card.id == card.id)
        #expect(viewModel.details?.deckName == "Japanese")
        #expect(viewModel.errorMessage == nil)
        #expect(!viewModel.isLoading)
    }

    @Test func reportsMissingCard() async throws {
        let viewModel = makeViewModel()

        await viewModel.load()

        #expect(viewModel.details == nil)
        #expect(viewModel.errorMessage == "Card not found.")
        #expect(!viewModel.isLoading)
    }

    @Test func reportsMissingDeck() async throws {
        let card = makeCard(idValue: 1, deckID: UUID(), front: "Question")
        let viewModel = makeViewModel(card: card)

        await viewModel.load()

        #expect(viewModel.details == nil)
        #expect(viewModel.errorMessage == "Deck not found.")
        #expect(!viewModel.isLoading)
    }

    @Test func representsEmptyHistory() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let card = makeCard(idValue: 1, deckID: deck.id, front: "Question")
        let viewModel = makeViewModel(deck: deck, card: card)

        await viewModel.load()

        #expect(viewModel.details?.reviews.isEmpty == true)
        #expect(!viewModel.hasReviewHistory)
    }

    @Test func representsReviewHistory() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let card = makeCard(idValue: 1, deckID: deck.id, front: "Question")
        let review = makeReview(idValue: 1, cardID: card.id)
        let viewModel = makeViewModel(deck: deck, card: card, reviews: [review])

        await viewModel.load()

        #expect(viewModel.details?.reviews.map(\.id) == [review.id])
        #expect(viewModel.hasReviewHistory)
    }

    @Test func updatesCardAndShowsTheSavedFaces() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let card = makeCard(idValue: 1, deckID: deck.id, front: "Question")
        let viewModel = makeViewModel(deck: deck, card: card)
        await viewModel.load()

        let isSaved = await viewModel.updateCard(front: "New question", back: "New answer")

        #expect(isSaved)
        #expect(viewModel.details?.card.front == "New question")
        #expect(viewModel.details?.card.back == "New answer")
        #expect(viewModel.errorMessage == nil)
    }

    @Test func rejectsAnEmptyFrontWhenUpdating() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let card = makeCard(idValue: 1, deckID: deck.id, front: "Question")
        let viewModel = makeViewModel(deck: deck, card: card)
        await viewModel.load()

        let isSaved = await viewModel.updateCard(front: .empty, back: "Answer")

        #expect(!isSaved)
        #expect(viewModel.details?.card.front == "Question")
        #expect(viewModel.errorMessage == "Enter the card front.")
    }

    private func makeViewModel(
        deck: Deck? = nil,
        card: Card? = nil,
        reviews: [Review] = []
    ) -> CardDetailsViewModel {
        let decks = deck.map { [$0] } ?? []
        let cards = card.map { [$0] } ?? []
        let cardRepository = InMemoryCardRepository(cards: cards)
        let getCardDetails = GetCardDetails(
            deckRepository: InMemoryDeckRepository(decks: decks),
            cardRepository: cardRepository,
            reviewHistoryRepository: InMemoryReviewHistoryRepository(reviews: reviews)
        )

        return CardDetailsViewModel(
            cardID: card?.id ?? UUID(),
            getCardDetails: getCardDetails,
            updateCard: UpdateCard(repository: cardRepository, clock: FixedClock(now: Date(timeIntervalSince1970: 1_000)))
        )
    }
}
