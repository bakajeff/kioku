import Foundation
import Observation

@MainActor
@Observable
final class DeckListViewModel {
    private let createDeckUseCase: CreateDeck
    private let listDecks: ListDecks
    private let listCards: ListCards
    private let buildStudyQueue: BuildStudyQueue
    private let updateDeck: UpdateDeck
    private let deleteDeck: DeleteDeck

    private(set) var decks: [Deck] = []
    private(set) var summaries: [UUID: DeckListItemSummary] = [:]
    var errorMessage: LocalizedStringResource?
    private(set) var isLoading = false
    private(set) var deckPendingDeletion: Deck?

    init(
        createDeck: CreateDeck,
        listDecks: ListDecks,
        listCards: ListCards,
        buildStudyQueue: BuildStudyQueue,
        updateDeck: UpdateDeck,
        deleteDeck: DeleteDeck
    ) {
        self.createDeckUseCase = createDeck
        self.listDecks = listDecks
        self.listCards = listCards
        self.buildStudyQueue = buildStudyQueue
        self.updateDeck = updateDeck
        self.deleteDeck = deleteDeck
    }

    func summary(for deck: Deck) -> DeckListItemSummary {
        summaries[deck.id] ?? DeckListItemSummary(totalCards: 0, cardsAvailableToStudy: 0)
    }

    func loadDecks() async {
        guard !isLoading else {
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            try await refreshDecks()
            errorMessage = nil
        } catch {
            errorMessage = "Unable to load decks."
        }
    }

    func createDeck(
        named name: String,
        speechLanguage: SpeechLanguage = .defaultLanguage
    ) async -> Bool {
        guard !isLoading else {
            return false
        }

        isLoading = true
        defer { isLoading = false }

        do {
            _ = try await createDeckUseCase(name: name, speechLanguage: speechLanguage)
            try await refreshDecks()
            errorMessage = nil
            return true
        } catch DomainError.emptyDeckName {
            errorMessage = "Enter a deck name."
        } catch {
            errorMessage = "Unable to create deck."
        }

        return false
    }

    func renameDeck(_ deck: Deck, name: String) async -> Bool {
        guard !isLoading else {
            return false
        }

        isLoading = true
        defer { isLoading = false }

        do {
            _ = try await updateDeck(id: deck.id, name: name)
            try await refreshDecks()
            errorMessage = nil
            return true
        } catch DomainError.emptyDeckName {
            errorMessage = "Enter a deck name."
        } catch DomainError.deckNotFound {
            errorMessage = "Deck not found."
        } catch {
            errorMessage = "Unable to rename deck."
        }

        return false
    }

    func requestDeleteDeck(_ deck: Deck) {
        deckPendingDeletion = deck
    }

    func cancelDeleteDeck() {
        deckPendingDeletion = nil
    }

    func confirmDeleteDeck(_ deck: Deck? = nil) async {
        guard !isLoading, let deck = deck ?? deckPendingDeletion else {
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            try await deleteDeck(id: deck.id)
            deckPendingDeletion = nil
            try await refreshDecks()
            errorMessage = nil
        } catch DomainError.deckNotFound {
            deckPendingDeletion = nil
            errorMessage = "Deck not found."
        } catch {
            errorMessage = "Unable to delete deck."
        }
    }

    private func refreshDecks() async throws {
        let decks = try await listDecks()
        self.decks = decks
        summaries = try await makeSummaries(for: decks)
    }

    private func makeSummaries(for decks: [Deck]) async throws -> [UUID: DeckListItemSummary] {
        var summaries: [UUID: DeckListItemSummary] = [:]

        for deck in decks {
            let cards = try await listCards(deckID: deck.id)
            let studyQueue = try await buildStudyQueue(deckID: deck.id)
            summaries[deck.id] = DeckListItemSummary(
                totalCards: cards.count,
                cardsAvailableToStudy: studyQueue.count
            )
        }

        return summaries
    }
}

struct DeckListItemSummary: Equatable, Sendable {
    let totalCards: Int
    let cardsAvailableToStudy: Int
}

#if DEBUG
extension DeckListViewModel {
    static func preview(
        decks: [Deck]? = nil,
        summaries: [UUID: DeckListItemSummary]? = nil,
        isLoading: Bool = false,
        errorMessage: LocalizedStringResource? = nil
    ) -> DeckListViewModel {
        let previewDecks = decks ?? PreviewFixtures.decks
        let viewModel = PreviewUseCaseFactory(decks: previewDecks).makeDeckListViewModel()
        viewModel.decks = previewDecks
        viewModel.summaries = summaries ?? Dictionary(
            uniqueKeysWithValues: previewDecks.map { ($0.id, PreviewFixtures.summary(for: $0)) }
        )
        viewModel.isLoading = isLoading
        viewModel.errorMessage = errorMessage
        return viewModel
    }
}
#endif
