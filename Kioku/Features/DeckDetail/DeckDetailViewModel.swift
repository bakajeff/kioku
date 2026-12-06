import Foundation
import OSLog
import Observation

@MainActor
@Observable
final class DeckDetailViewModel {
    let deckID: UUID
    private let getDeck: GetDeck
    private let createCardUseCase: CreateCard
    private let listCardsUseCase: ListCards
    private let summarizeDecks: SummarizeDecks
    private let updateCardUseCase: UpdateCard
    private let deleteCardUseCase: DeleteCard
    private let updateDeckUseCase: UpdateDeck
    private let deleteDeckUseCase: DeleteDeck
    private let voiceCatalog: any VoiceCatalog

    private(set) var deck: Deck?
    private(set) var cards: [Card] = []
    private(set) var summary = DeckSummary.empty
    var errorMessage: LocalizedStringResource?
    private(set) var isLoading = false

    init(
        deckID: UUID,
        getDeck: GetDeck,
        createCard: CreateCard,
        listCards: ListCards,
        summarizeDecks: SummarizeDecks,
        updateCard: UpdateCard,
        deleteCard: DeleteCard,
        updateDeck: UpdateDeck,
        deleteDeck: DeleteDeck,
        voiceCatalog: any VoiceCatalog
    ) {
        self.deckID = deckID
        self.getDeck = getDeck
        createCardUseCase = createCard
        listCardsUseCase = listCards
        self.summarizeDecks = summarizeDecks
        updateCardUseCase = updateCard
        deleteCardUseCase = deleteCard
        updateDeckUseCase = updateDeck
        deleteDeckUseCase = deleteDeck
        self.voiceCatalog = voiceCatalog
    }

    /// Lets the deck editor suggest downloading a better voice when only the basic one is installed.
    func hasNaturalVoice(for language: SpeechLanguage) -> Bool {
        voiceCatalog.hasNaturalVoice(for: language)
    }

    func editDeck(name: String, speechLanguage: SpeechLanguage) async -> Bool {
        do {
            deck = try await updateDeckUseCase(id: deckID, name: name, speechLanguage: speechLanguage)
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

    /// Deletes the deck with its cards and review history. Returns whether it is gone, so the
    /// screen can leave.
    func deleteDeck() async -> Bool {
        do {
            try await deleteDeckUseCase(id: deckID)
            return true
        } catch DomainError.deckNotFound {
            errorMessage = "Deck not found."
        } catch {
            Logger.decks.error("Delete deck failed: \(error.logSummary, privacy: .public) \(error, privacy: .private)")
            errorMessage = "Unable to delete deck."
        }

        return false
    }

    func load() async {
        isLoading = true
        defer { isLoading = false }

        do {
            deck = try await getDeck(id: deckID)
            cards = try await listCardsUseCase(deckID: deckID)
            summary = summarizeDecks(cards: cards)
            errorMessage = nil
        } catch DomainError.deckNotFound {
            errorMessage = "Deck not found."
        } catch {
            Logger.cards.error("Load cards failed: \(error.logSummary, privacy: .public) \(error, privacy: .private)")
            errorMessage = "Unable to load cards."
        }
    }

    func createCard(front: RichText, back: RichText) async -> Bool {
        do {
            _ = try await createCardUseCase(deckID: deckID, front: front, back: back)
            await load()
            return true
        } catch DomainError.emptyCardFront {
            errorMessage = "Enter the card front."
        } catch DomainError.deckNotFound {
            errorMessage = "Deck not found."
        } catch {
            Logger.cards.error("Create card failed: \(error.logSummary, privacy: .public) \(error, privacy: .private)")
            errorMessage = "Unable to create card."
        }

        return false
    }

    func updateCard(_ card: Card, front: RichText, back: RichText) async -> Bool {
        do {
            _ = try await updateCardUseCase(id: card.id, front: front, back: back)
            await load()
            return true
        } catch DomainError.emptyCardFront {
            errorMessage = "Enter the card front."
        } catch DomainError.cardNotFound {
            errorMessage = "Card not found."
        } catch {
            Logger.cards.error("Update card failed: \(error.logSummary, privacy: .public) \(error, privacy: .private)")
            errorMessage = "Unable to update card."
        }

        return false
    }

    func deleteCard(_ card: Card) async {
        do {
            try await deleteCardUseCase(id: card.id)
            await load()
        } catch DomainError.cardNotFound {
            errorMessage = "Card not found."
        } catch {
            Logger.cards.error("Delete card failed: \(error.logSummary, privacy: .public) \(error, privacy: .private)")
            errorMessage = "Unable to delete card."
        }
    }
}

#if DEBUG
extension DeckDetailViewModel {
    static func preview(
        deck: Deck? = nil,
        cards: [Card]? = nil,
        summary: DeckSummary? = nil,
        isLoading: Bool = false,
        errorMessage: LocalizedStringResource? = nil
    ) -> DeckDetailViewModel {
        let previewDeck = deck ?? PreviewFixtures.languageDeck
        let previewCards = cards ?? PreviewFixtures.cards.filter { $0.deckID == previewDeck.id }
        let factory = ViewModelFactory.preview()
        let viewModel = factory.makeDeckDetailViewModel(deckID: previewDeck.id)
        viewModel.deck = previewDeck
        viewModel.cards = previewCards
        viewModel.summary = summary ?? PreviewFixtures.summary(for: previewCards)
        viewModel.isLoading = isLoading
        viewModel.errorMessage = errorMessage
        return viewModel
    }
}
#endif
