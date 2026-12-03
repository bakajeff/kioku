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

        #expect(dependencies.viewModel.summary(for: japaneseDeck) == DeckSummary(
            totalCards: 2,
            cardsAvailableToStudy: 1
        ))
        #expect(dependencies.viewModel.summary(for: spanishDeck) == DeckSummary(
            totalCards: 1,
            cardsAvailableToStudy: 1
        ))
    }

    @Test func createDeckRefreshesSummaries() async throws {
        let dependencies = makeDependencies(decks: [])

        let didCreate = await dependencies.viewModel.createDeck(
            named: "Japanese",
            speechLanguage: .japaneseJapan
        )

        let deck = try #require(dependencies.viewModel.decks.first)
        #expect(didCreate)
        #expect(deck.name == "Japanese")
        #expect(deck.speechLanguage == .japaneseJapan)
        #expect(dependencies.viewModel.summary(for: deck) == DeckSummary(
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
        #expect(dependencies.viewModel.errorMessage == "Enter a deck name.")
        #expect(!dependencies.viewModel.isLoading)
    }

    @Test func editDeckRefreshesList() async throws {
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

        let didRename = await dependencies.viewModel.editDeck(deck, name: "New", speechLanguage: .japaneseJapan)

        #expect(didRename)
        #expect(dependencies.viewModel.decks.map(\.name) == ["New"])
        #expect(dependencies.viewModel.decks.first?.speechLanguage == .japaneseJapan)
        let renamedDeck = try #require(dependencies.viewModel.decks.first)
        #expect(dependencies.viewModel.summary(for: renamedDeck) == DeckSummary(
            totalCards: 1,
            cardsAvailableToStudy: 1
        ))
        #expect(dependencies.viewModel.errorMessage == nil)
        #expect(!dependencies.viewModel.isLoading)
    }

    @Test func editDeckReportsValidationFailure() async throws {
        let deck = makeDeck(idValue: 1, name: "Old")
        let dependencies = makeDependencies(decks: [deck])
        await dependencies.viewModel.loadDecks()

        let didRename = await dependencies.viewModel.editDeck(deck, name: "  ", speechLanguage: deck.speechLanguage)

        #expect(!didRename)
        #expect(dependencies.viewModel.decks == [deck])
        #expect(dependencies.viewModel.errorMessage == "Enter a deck name.")
        #expect(!dependencies.viewModel.isLoading)
    }

    @Test func confirmDeleteDeckClearsPendingDeckAndRefreshesList() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let otherDeck = makeDeck(idValue: 2, name: "Spanish")
        let card = makeCard(idValue: 1, deckID: deck.id, front: "Question")
        let otherCard = makeCard(idValue: 2, deckID: otherDeck.id, front: "Hola")
        let cardRepository = InMemoryCardRepository(cards: [card, otherCard])
        let dependencies = makeDependencies(
            decks: [deck, otherDeck],
            cardRepository: cardRepository
        )
        await dependencies.viewModel.loadDecks()

        dependencies.viewModel.requestDeleteDeck(deck)
        await dependencies.viewModel.confirmDeleteDeck()

        #expect(dependencies.viewModel.deckPendingDeletion == nil)
        #expect(dependencies.viewModel.decks == [otherDeck])
        #expect(dependencies.viewModel.summary(for: otherDeck) == DeckSummary(
            totalCards: 1,
            cardsAvailableToStudy: 1
        ))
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

    @Test func editingADeckKeepsSummariesWithoutRecountingCards() async throws {
        let now = Date(timeIntervalSince1970: 9_000)
        let deck = makeDeck(idValue: 1, name: "Old")
        let cardRepository = CountingCardRepository(cards: [
            makeCard(idValue: 1, deckID: deck.id, front: "Due", scheduling: makeSchedulingState(dueDate: now))
        ])
        let dependencies = makeDependencies(decks: [deck], now: now, countingRepository: cardRepository)
        await dependencies.viewModel.loadDecks()
        let countsAfterLoad = await cardRepository.countCallCount

        _ = await dependencies.viewModel.editDeck(deck, name: "New", speechLanguage: deck.speechLanguage)

        #expect(await cardRepository.countCallCount == countsAfterLoad)
        let editedDeck = try #require(dependencies.viewModel.decks.first)
        #expect(dependencies.viewModel.summary(for: editedDeck) == DeckSummary(totalCards: 1, cardsAvailableToStudy: 1))
    }

    @Test func deletingADeckDropsItsSummaryWithoutRecountingCards() async throws {
        let now = Date(timeIntervalSince1970: 9_000)
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let cardRepository = CountingCardRepository(cards: [
            makeCard(idValue: 1, deckID: deck.id, front: "Due", scheduling: makeSchedulingState(dueDate: now))
        ])
        let dependencies = makeDependencies(decks: [deck], now: now, countingRepository: cardRepository)
        await dependencies.viewModel.loadDecks()
        let countsAfterLoad = await cardRepository.countCallCount

        await dependencies.viewModel.confirmDeleteDeck(deck)

        #expect(await cardRepository.countCallCount == countsAfterLoad)
        #expect(dependencies.viewModel.summaries.isEmpty)
    }

    @Test func reportsWhichLanguagesHaveANaturalVoice() {
        let dependencies = makeDependencies(decks: [])

        #expect(dependencies.viewModel.hasNaturalVoice(for: .englishUnitedStates))
        #expect(!dependencies.viewModel.hasNaturalVoice(for: .japaneseJapan))
    }

    private func makeDependencies(
        decks: [Deck],
        cards: [Card] = [],
        now: Date = Date(timeIntervalSince1970: 9_000),
        cardRepository: InMemoryCardRepository = InMemoryCardRepository(),
        countingRepository: CountingCardRepository? = nil
    ) -> DeckListViewModelDependencies {
        let cardRepository: any CardRepository = countingRepository
            ?? (cards.isEmpty ? cardRepository : InMemoryCardRepository(cards: cards))
        let deckRepository = InMemoryDeckRepository(decks: decks)
        let clock = FixedClock(now: now)
        let viewModel = DeckListViewModel(
            createDeck: CreateDeck(
                repository: deckRepository,
                clock: clock,
                uuidGenerator: FixedUUIDGenerator(uuid: UUID(uuidString: "00000000-0000-0000-0000-000000000999")!)
            ),
            listDecks: ListDecks(repository: deckRepository),
            summarizeDecks: SummarizeDecks(cardRepository: cardRepository, clock: clock),
            updateDeck: UpdateDeck(repository: deckRepository, clock: clock),
            deleteDeck: DeleteDeck(repository: deckRepository),
            voiceCatalog: PreviewVoiceCatalog(languagesWithNaturalVoice: [.englishUnitedStates])
        )

        return DeckListViewModelDependencies(viewModel: viewModel)
    }
}

private struct DeckListViewModelDependencies {
    let viewModel: DeckListViewModel
}

/// Records how often the list asks the store to count cards.
private actor CountingCardRepository: CardRepository {
    private let wrapped: InMemoryCardRepository
    private(set) var countCallCount = 0

    init(cards: [Card]) {
        wrapped = InMemoryCardRepository(cards: cards)
    }

    func save(_ card: Card) async { await wrapped.save(card) }
    func card(id: UUID) async -> Card? { await wrapped.card(id: id) }
    func allCards() async -> [Card] { await wrapped.allCards() }
    func cards(deckID: UUID) async -> [Card] { await wrapped.cards(deckID: deckID) }
    func delete(id: UUID) async { await wrapped.delete(id: id) }

    func countCards(deckID: UUID, dueBy date: Date?) async -> Int {
        countCallCount += 1
        return await wrapped.countCards(deckID: deckID, dueBy: date)
    }
}
