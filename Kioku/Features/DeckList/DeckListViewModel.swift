import Foundation
import OSLog
import Observation

@MainActor
@Observable
final class DeckListViewModel {
    private let createDeckUseCase: CreateDeck
    private let listDecks: ListDecks
    private let summarizeDecks: SummarizeDecks
    private let updateDeck: UpdateDeck
    private let deleteDeck: DeleteDeck
    private let voiceCatalog: any VoiceCatalog

    private(set) var decks: [Deck] = []
    private(set) var summaries: [UUID: DeckSummary] = [:]
    var errorMessage: LocalizedStringResource?
    private(set) var isLoading = false
    private(set) var deckPendingDeletion: Deck?

    init(
        createDeck: CreateDeck,
        listDecks: ListDecks,
        summarizeDecks: SummarizeDecks,
        updateDeck: UpdateDeck,
        deleteDeck: DeleteDeck,
        voiceCatalog: any VoiceCatalog
    ) {
        self.createDeckUseCase = createDeck
        self.listDecks = listDecks
        self.summarizeDecks = summarizeDecks
        self.updateDeck = updateDeck
        self.deleteDeck = deleteDeck
        self.voiceCatalog = voiceCatalog
    }

    /// Lets the deck editor suggest downloading a better voice when only the basic one is installed.
    func hasNaturalVoice(for language: SpeechLanguage) -> Bool {
        voiceCatalog.hasNaturalVoice(for: language)
    }

    func summary(for deck: Deck) -> DeckSummary {
        summaries[deck.id] ?? .empty
    }

    func loadDecks() async {
        guard !isLoading else {
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            try await reloadDecks()
            try await reloadSummaries()
            errorMessage = nil
        } catch {
            Logger.decks.error("Load decks failed: \(error.logSummary, privacy: .public) \(error, privacy: .private)")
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
            let deck = try await createDeckUseCase(name: name, speechLanguage: speechLanguage)
            try await reloadDecks()
            // A new deck has no cards, so there is nothing to count.
            summaries[deck.id] = .empty
            errorMessage = nil
            return true
        } catch DomainError.emptyDeckName {
            errorMessage = "Enter a deck name."
        } catch {
            Logger.decks.error("Create deck failed: \(error.logSummary, privacy: .public) \(error, privacy: .private)")
            errorMessage = "Unable to create deck."
        }

        return false
    }

    func editDeck(_ deck: Deck, name: String, speechLanguage: SpeechLanguage) async -> Bool {
        guard !isLoading else {
            return false
        }

        isLoading = true
        defer { isLoading = false }

        do {
            _ = try await updateDeck(id: deck.id, name: name, speechLanguage: speechLanguage)
            // Renaming or changing the language leaves the cards, and so the summaries, untouched.
            try await reloadDecks()
            errorMessage = nil
            return true
        } catch DomainError.emptyDeckName {
            errorMessage = "Enter a deck name."
        } catch DomainError.deckNotFound {
            errorMessage = "Deck not found."
        } catch {
            Logger.decks.error("Save deck failed: \(error.logSummary, privacy: .public) \(error, privacy: .private)")
            errorMessage = "Unable to save deck."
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
            summaries[deck.id] = nil
            try await reloadDecks()
            errorMessage = nil
        } catch DomainError.deckNotFound {
            deckPendingDeletion = nil
            errorMessage = "Deck not found."
        } catch {
            Logger.decks.error("Delete deck failed: \(error.logSummary, privacy: .public) \(error, privacy: .private)")
            errorMessage = "Unable to delete deck."
        }
    }

    /// Decks are few and cheap to list; it keeps their sort order in one place, `ListDecks`.
    private func reloadDecks() async throws {
        decks = try await listDecks()
    }

    /// Counts cards for every deck. Only needed when cards may have changed: on load, on returning
    /// to the list from a deck, and after a study session.
    private func reloadSummaries() async throws {
        summaries = try await summarizeDecks(deckIDs: decks.map(\.id))
    }
}

#if DEBUG
extension DeckListViewModel {
    static func preview(
        decks: [Deck]? = nil,
        summaries: [UUID: DeckSummary]? = nil,
        isLoading: Bool = false,
        errorMessage: LocalizedStringResource? = nil
    ) -> DeckListViewModel {
        let previewDecks = decks ?? PreviewFixtures.decks
        let viewModel = ViewModelFactory.preview(decks: previewDecks).makeDeckListViewModel()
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
