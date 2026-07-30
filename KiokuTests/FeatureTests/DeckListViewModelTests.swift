import Foundation
import Testing
@testable import Kioku

@MainActor
struct DeckListViewModelTests {
    @Test func loadDecksBuildsDeckSummaries() async throws {
        let now = Date(timeIntervalSince1970: 9_000)
        let japaneseDeck = makeDeck(idValue: 1, name: "Japanese")
        let spanishDeck = makeDeck(idValue: 2, name: "Spanish")
        let dueCard = makeCard(
            idValue: 1,
            deckID: japaneseDeck.id,
            front: "Due",
            scheduling: makeSchedulingState(dueDate: now)
        )
        let futureCard = makeCard(
            idValue: 2,
            deckID: japaneseDeck.id,
            front: "Future",
            scheduling: makeSchedulingState(dueDate: now.addingTimeInterval(3_600))
        )
        let spanishDueCard = makeCard(
            idValue: 3,
            deckID: spanishDeck.id,
            front: "Hola",
            scheduling: makeSchedulingState(dueDate: now)
        )
        let dependencies = makeDependencies(
            decks: [japaneseDeck, spanishDeck],
            cards: [dueCard, futureCard, spanishDueCard],
            now: now
        )

        await dependencies.viewModel.loadDecks()

        #expect(dependencies.viewModel.summary(for: japaneseDeck) == DeckListItemSummary(
            totalCards: 2,
            cardsAvailableToStudy: 1
        ))
        #expect(dependencies.viewModel.summary(for: spanishDeck) == DeckListItemSummary(
            totalCards: 1,
            cardsAvailableToStudy: 1
        ))
    }

    @Test func createDeckRefreshesSummaries() async throws {
        let dependencies = makeDependencies(decks: [])

        let didCreate = await dependencies.viewModel.createDeck(named: "Japanese")

        let deck = try #require(dependencies.viewModel.decks.first)
        #expect(didCreate)
        #expect(deck.name == "Japanese")
        #expect(dependencies.viewModel.summary(for: deck) == DeckListItemSummary(
            totalCards: 0,
            cardsAvailableToStudy: 0
        ))
        #expect(dependencies.viewModel.errorMessage == nil)
        #expect(!dependencies.viewModel.isLoading)
    }

    @Test func createDeckReportsValidationFailure() async throws {
        let dependencies = makeDependencies(decks: [])

        let didCreate = await dependencies.viewModel.createDeck(named: "  ")

        #expect(!didCreate)
        #expect(dependencies.viewModel.decks.isEmpty)
        #expect(dependencies.viewModel.errorMessage == "Informe um nome para o baralho.")
        #expect(!dependencies.viewModel.isLoading)
    }

    @Test func renameDeckRefreshesList() async throws {
        let deck = makeDeck(idValue: 1, name: "Old")
        let now = Date(timeIntervalSince1970: 9_000)
        let card = makeCard(
            idValue: 1,
            deckID: deck.id,
            front: "Question",
            scheduling: makeSchedulingState(dueDate: now)
        )
        let dependencies = makeDependencies(decks: [deck], cards: [card], now: now)
        await dependencies.viewModel.loadDecks()

        let didRename = await dependencies.viewModel.renameDeck(deck, name: "New")

        #expect(didRename)
        #expect(dependencies.viewModel.decks.map(\.name) == ["New"])
        let renamedDeck = try #require(dependencies.viewModel.decks.first)
        #expect(dependencies.viewModel.summary(for: renamedDeck) == DeckListItemSummary(
            totalCards: 1,
            cardsAvailableToStudy: 1
        ))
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
        let otherCard = makeCard(idValue: 2, deckID: otherDeck.id, front: "Hola")
        let review = makeReview(idValue: 1, cardID: card.id)
        let cardRepository = InMemoryCardRepository(cards: [card, otherCard])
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
        #expect(dependencies.viewModel.summary(for: otherDeck) == DeckListItemSummary(
            totalCards: 1,
            cardsAvailableToStudy: 1
        ))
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
        cards: [Card] = [],
        now: Date = Date(timeIntervalSince1970: 9_000),
        cardRepository: InMemoryCardRepository = InMemoryCardRepository(),
        reviewHistoryRepository: InMemoryReviewHistoryRepository = InMemoryReviewHistoryRepository()
    ) -> DeckListViewModelDependencies {
        let cardRepository = cards.isEmpty ? cardRepository : InMemoryCardRepository(cards: cards)
        let deckRepository = InMemoryDeckRepository(
            decks: decks,
            cardRepository: cardRepository,
            reviewHistoryRepository: reviewHistoryRepository
        )
        let clock = FixedClock(now: now)
        let viewModel = DeckListViewModel(
            createDeck: CreateDeck(
                repository: deckRepository,
                clock: clock,
                uuidGenerator: FixedUUIDGenerator(uuid: UUID(uuidString: "00000000-0000-0000-0000-000000000999")!)
            ),
            listDecks: ListDecks(repository: deckRepository),
            listCards: ListCards(deckRepository: deckRepository, cardRepository: cardRepository),
            buildStudyQueue: BuildStudyQueue(
                deckRepository: deckRepository,
                cardRepository: cardRepository,
                clock: clock
            ),
            updateDeck: UpdateDeck(repository: deckRepository, clock: clock),
            deleteDeck: DeleteDeck(repository: deckRepository)
        )

        return DeckListViewModelDependencies(viewModel: viewModel)
    }
}

private struct DeckListViewModelDependencies {
    let viewModel: DeckListViewModel
}
