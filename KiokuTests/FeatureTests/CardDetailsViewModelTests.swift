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

        #expect(viewModel.details?.id == card.id)
        #expect(viewModel.details?.deckName == "Japanese")
        #expect(viewModel.errorMessage == nil)
        #expect(!viewModel.isLoading)
    }

    @Test func reportsMissingCard() async throws {
        let viewModel = makeViewModel()

        await viewModel.load()

        #expect(viewModel.details == nil)
        #expect(viewModel.errorMessage == "Cartao nao encontrado.")
        #expect(!viewModel.isLoading)
    }

    @Test func reportsMissingDeck() async throws {
        let card = makeCard(idValue: 1, deckID: UUID(), front: "Question")
        let viewModel = makeViewModel(card: card)

        await viewModel.load()

        #expect(viewModel.details == nil)
        #expect(viewModel.errorMessage == "Baralho nao encontrado.")
        #expect(!viewModel.isLoading)
    }

    @Test func representsEmptyHistory() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let card = makeCard(idValue: 1, deckID: deck.id, front: "Question")
        let viewModel = makeViewModel(deck: deck, card: card)

        await viewModel.load()

        #expect(viewModel.details?.reviewHistory.isEmpty == true)
        #expect(!viewModel.hasReviewHistory)
    }

    @Test func representsReviewHistory() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let card = makeCard(idValue: 1, deckID: deck.id, front: "Question")
        let review = makeReview(idValue: 1, cardID: card.id)
        let viewModel = makeViewModel(deck: deck, card: card, reviews: [review])

        await viewModel.load()

        #expect(viewModel.details?.reviewHistory.map(\.id) == [review.id])
        #expect(viewModel.hasReviewHistory)
    }

    private func makeViewModel(
        deck: Deck? = nil,
        card: Card? = nil,
        reviews: [Review] = []
    ) -> CardDetailsViewModel {
        let decks = deck.map { [$0] } ?? []
        let cards = card.map { [$0] } ?? []
        let getCardDetails = GetCardDetails(
            deckRepository: InMemoryDeckRepository(decks: decks),
            cardRepository: InMemoryCardRepository(cards: cards),
            reviewHistoryRepository: InMemoryReviewHistoryRepository(reviews: reviews),
            clock: FixedClock(now: Date(timeIntervalSince1970: 10_000))
        )

        return CardDetailsViewModel(
            cardID: card?.id ?? UUID(),
            getCardDetails: getCardDetails
        )
    }
}
