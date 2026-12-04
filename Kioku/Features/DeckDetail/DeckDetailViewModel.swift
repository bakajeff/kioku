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
        deleteCard: DeleteCard
    ) {
        self.deckID = deckID
        self.getDeck = getDeck
        createCardUseCase = createCard
        listCardsUseCase = listCards
        self.summarizeDecks = summarizeDecks
        updateCardUseCase = updateCard
        deleteCardUseCase = deleteCard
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

    func createCard(front: String, back: String) async -> Bool {
        do {
            _ = try await createCardUseCase(deckID: deckID, front: RichText(front), back: RichText(back))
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

    func updateCard(_ card: Card, front: String, back: String) async -> Bool {
        do {
            _ = try await updateCardUseCase(id: card.id, front: RichText(front), back: RichText(back))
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
