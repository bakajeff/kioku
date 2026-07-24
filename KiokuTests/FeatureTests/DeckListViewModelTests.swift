import Foundation
import Testing
@testable import Kioku

@MainActor
struct DeckListViewModelTests {
    @Test func renameDeckRefreshesList() async throws {
        let deck = makeDeck(idValue: 1, name: "Old")
        let dependencies = makeDependencies(decks: [deck])
        await dependencies.viewModel.loadDecks()

        let didRename = await dependencies.viewModel.renameDeck(deck, name: "New")

        #expect(didRename)
        #expect(dependencies.viewModel.decks.map(\.name) == ["New"])
        #expect(dependencies.viewModel.errorMessage == nil)
        #expect(!dependencies.viewModel.isLoading)
    }

    @Test func renameDeckReportsValidationFailure() async throws {
        let deck = makeDeck(idValue: 1, name: "Old")
        let dependencies = makeDependencies(decks: [deck])
        await dependencies.viewModel.loadDecks()

        let didRename = await dependencies.viewModel.renameDeck(deck, name: "  ")

        #expect(!didRename)
        #expect(dependencies.viewModel.decks == [deck])
        #expect(dependencies.viewModel.errorMessage == "Informe um nome para o baralho.")
        #expect(!dependencies.viewModel.isLoading)
    }

    @Test func confirmDeleteDeckClearsPendingDeckAndRefreshesList() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let otherDeck = makeDeck(idValue: 2, name: "Spanish")
        let card = makeCard(idValue: 1, deckID: deck.id, front: "Question")
        let review = makeReview(idValue: 1, cardID: card.id)
        let cardRepository = InMemoryCardRepository(cards: [card])
        let reviewHistoryRepository = InMemoryReviewHistoryRepository(reviews: [review])
        let dependencies = makeDependencies(
            decks: [deck, otherDeck],
            cardRepository: cardRepository,
            reviewHistoryRepository: reviewHistoryRepository
        )
        await dependencies.viewModel.loadDecks()

        dependencies.viewModel.requestDeleteDeck(deck)
        await dependencies.viewModel.confirmDeleteDeck()

        #expect(dependencies.viewModel.deckPendingDeletion == nil)
        #expect(dependencies.viewModel.decks == [otherDeck])
        #expect(await cardRepository.card(id: card.id) == nil)
        #expect(await reviewHistoryRepository.reviews(cardID: card.id).isEmpty)
        #expect(dependencies.viewModel.errorMessage == nil)
    }

    @Test func cancelDeleteDeckClearsPendingDeck() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let dependencies = makeDependencies(decks: [deck])

        dependencies.viewModel.requestDeleteDeck(deck)
        dependencies.viewModel.cancelDeleteDeck()

        #expect(dependencies.viewModel.deckPendingDeletion == nil)
    }

    @Test func confirmDeleteDeckAcceptsCapturedDeckAfterDialogDismissal() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let dependencies = makeDependencies(decks: [deck])
        await dependencies.viewModel.loadDecks()

        dependencies.viewModel.requestDeleteDeck(deck)
        dependencies.viewModel.cancelDeleteDeck()
        await dependencies.viewModel.confirmDeleteDeck(deck)

        #expect(dependencies.viewModel.decks.isEmpty)
        #expect(dependencies.viewModel.deckPendingDeletion == nil)
        #expect(dependencies.viewModel.errorMessage == nil)
    }

    private func makeDependencies(
        decks: [Deck],
        cardRepository: InMemoryCardRepository = InMemoryCardRepository(),
        reviewHistoryRepository: InMemoryReviewHistoryRepository = InMemoryReviewHistoryRepository()
    ) -> DeckListViewModelDependencies {
        let deckRepository = InMemoryDeckRepository(
            decks: decks,
            cardRepository: cardRepository,
            reviewHistoryRepository: reviewHistoryRepository
        )
        let clock = FixedClock(now: Date(timeIntervalSince1970: 9_000))
        let viewModel = DeckListViewModel(
            createDeck: CreateDeck(
                repository: deckRepository,
                clock: clock,
                uuidGenerator: FixedUUIDGenerator(uuid: UUID(uuidString: "00000000-0000-0000-0000-000000000999")!)
            ),
            listDecks: ListDecks(repository: deckRepository),
            updateDeck: UpdateDeck(repository: deckRepository, clock: clock),
            deleteDeck: DeleteDeck(repository: deckRepository)
        )

        return DeckListViewModelDependencies(viewModel: viewModel)
    }
}

private struct DeckListViewModelDependencies {
    let viewModel: DeckListViewModel
}
