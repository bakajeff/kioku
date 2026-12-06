import Foundation
import Testing
@testable import Kioku

@MainActor
struct DeckDetailViewModelTests {
    @Test func loadBuildsDeckSummary() async throws {
        let now = Date(timeIntervalSince1970: 9_000)
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let dueCard = makeCard(
            idValue: 1,
            deckID: deck.id,
            front: "Due",
            scheduling: makeSchedulingState(dueDate: now)
        )
        let futureCard = makeCard(
            idValue: 2,
            deckID: deck.id,
            front: "Future",
            scheduling: makeSchedulingState(dueDate: now.addingTimeInterval(3_600))
        )
        let dependencies = makeDependencies(deck: deck, cards: [dueCard, futureCard], now: now)

        await dependencies.viewModel.load()

        #expect(dependencies.viewModel.deck == deck)
        #expect(dependencies.viewModel.cards == [dueCard, futureCard])
        #expect(dependencies.viewModel.summary == DeckSummary(
            totalCards: 2,
            cardsAvailableToStudy: 1
        ))
        #expect(dependencies.viewModel.errorMessage == nil)
    }

    @Test func createCardRefreshesSummary() async throws {
        let now = Date(timeIntervalSince1970: 9_000)
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let dependencies = makeDependencies(deck: deck, now: now)

        let didCreate = await dependencies.viewModel.createCard(front: "Question", back: "Answer")

        #expect(didCreate)
        #expect(dependencies.viewModel.summary == DeckSummary(
            totalCards: 1,
            cardsAvailableToStudy: 1
        ))
    }

    @Test func deleteCardRefreshesSummary() async throws {
        let now = Date(timeIntervalSince1970: 9_000)
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let card = makeCard(
            idValue: 1,
            deckID: deck.id,
            front: "Question",
            scheduling: makeSchedulingState(dueDate: now)
        )
        let dependencies = makeDependencies(deck: deck, cards: [card], now: now)
        await dependencies.viewModel.load()

        await dependencies.viewModel.deleteCard(card)

        #expect(dependencies.viewModel.cards.isEmpty)
        #expect(dependencies.viewModel.summary == DeckSummary(
            totalCards: 0,
            cardsAvailableToStudy: 0
        ))
    }

    @Test func editDeckShowsTheNewName() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let dependencies = makeDependencies(deck: deck)
        await dependencies.viewModel.load()

        let isSaved = await dependencies.viewModel.editDeck(name: "日本語", speechLanguage: .japaneseJapan)

        #expect(isSaved)
        #expect(dependencies.viewModel.deck?.name == "日本語")
        #expect(dependencies.viewModel.deck?.speechLanguage == .japaneseJapan)
        #expect(await dependencies.deckRepository.deck(id: deck.id)?.name == "日本語")
    }

    @Test func editDeckRejectsAnEmptyName() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let dependencies = makeDependencies(deck: deck)
        await dependencies.viewModel.load()

        let isSaved = await dependencies.viewModel.editDeck(name: "  ", speechLanguage: .japaneseJapan)

        #expect(!isSaved)
        #expect(dependencies.viewModel.deck?.name == "Japanese")
        #expect(dependencies.viewModel.errorMessage == "Enter a deck name.")
    }

    @Test func deleteDeckRemovesIt() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let dependencies = makeDependencies(deck: deck)

        let isDeleted = await dependencies.viewModel.deleteDeck()

        #expect(isDeleted)
        #expect(await dependencies.deckRepository.deck(id: deck.id) == nil)
    }

    @Test func reportsNaturalVoices() {
        let dependencies = makeDependencies(deck: makeDeck(idValue: 1, name: "Japanese"))

        #expect(dependencies.viewModel.hasNaturalVoice(for: .englishUnitedStates))
        #expect(!dependencies.viewModel.hasNaturalVoice(for: .japaneseJapan))
    }

    private func makeDependencies(
        deck: Deck,
        cards: [Card] = [],
        now: Date = Date(timeIntervalSince1970: 9_000)
    ) -> DeckDetailViewModelDependencies {
        let deckRepository = InMemoryDeckRepository(decks: [deck])
        let cardRepository = InMemoryCardRepository(cards: cards)
        let clock = FixedClock(now: now)
        let viewModel = DeckDetailViewModel(
            deckID: deck.id,
            getDeck: GetDeck(repository: deckRepository),
            createCard: CreateCard(
                deckRepository: deckRepository,
                cardRepository: cardRepository,
                clock: clock,
                uuidGenerator: FixedUUIDGenerator(uuid: UUID(uuidString: "00000000-0000-0000-0000-000000000999")!)
            ),
            listCards: ListCards(deckRepository: deckRepository, cardRepository: cardRepository),
            summarizeDecks: SummarizeDecks(cardRepository: cardRepository, clock: clock),
            updateCard: UpdateCard(repository: cardRepository, clock: clock),
            deleteCard: DeleteCard(repository: cardRepository),
            updateDeck: UpdateDeck(repository: deckRepository, clock: clock),
            deleteDeck: DeleteDeck(repository: deckRepository),
            voiceCatalog: PreviewVoiceCatalog(languagesWithNaturalVoice: [.englishUnitedStates])
        )

        return DeckDetailViewModelDependencies(viewModel: viewModel, deckRepository: deckRepository)
    }
}

private struct DeckDetailViewModelDependencies {
    let viewModel: DeckDetailViewModel
    let deckRepository: InMemoryDeckRepository
}
