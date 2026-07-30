import Foundation
import Observation

@MainActor
@Observable
final class DeckDetailViewModel {
    private let deckID: UUID
    private let getDeck: GetDeck
    private let createCardUseCase: CreateCard
    private let listCardsUseCase: ListCards
    private let buildStudyQueue: BuildStudyQueue
    private let updateCardUseCase: UpdateCard
    private let deleteCardUseCase: DeleteCard

    private(set) var deck: Deck?
    private(set) var cards: [Card] = []
    private(set) var summary = DeckDetailSummary(totalCards: 0, cardsAvailableToStudy: 0)
    var errorMessage: String?
    private(set) var isLoading = false

    init(
        deckID: UUID,
        getDeck: GetDeck,
        createCard: CreateCard,
        listCards: ListCards,
        buildStudyQueue: BuildStudyQueue,
        updateCard: UpdateCard,
        deleteCard: DeleteCard
    ) {
        self.deckID = deckID
        self.getDeck = getDeck
        createCardUseCase = createCard
        listCardsUseCase = listCards
        self.buildStudyQueue = buildStudyQueue
        updateCardUseCase = updateCard
        deleteCardUseCase = deleteCard
    }

    func load() async {
        isLoading = true
        defer { isLoading = false }

        do {
            deck = try await getDeck(id: deckID)
            cards = try await listCardsUseCase(deckID: deckID)
            let studyQueue = try await buildStudyQueue(deckID: deckID)
            summary = DeckDetailSummary(
                totalCards: cards.count,
                cardsAvailableToStudy: studyQueue.count
            )
            errorMessage = nil
        } catch DomainError.deckNotFound {
            errorMessage = "Baralho nao encontrado."
        } catch {
            errorMessage = "Nao foi possivel carregar os cartoes."
        }
    }

    func createCard(front: String, back: String) async -> Bool {
        do {
            _ = try await createCardUseCase(deckID: deckID, front: front, back: back)
            await load()
            return true
        } catch DomainError.emptyCardFront {
            errorMessage = "Informe a frente do cartao."
        } catch DomainError.deckNotFound {
            errorMessage = "Baralho nao encontrado."
        } catch {
            errorMessage = "Nao foi possivel criar o cartao."
        }

        return false
    }

    func updateCard(_ card: Card, front: String, back: String) async -> Bool {
        do {
            _ = try await updateCardUseCase(id: card.id, front: front, back: back)
            await load()
            return true
        } catch DomainError.emptyCardFront {
            errorMessage = "Informe a frente do cartao."
        } catch DomainError.cardNotFound {
            errorMessage = "Cartao nao encontrado."
        } catch {
            errorMessage = "Nao foi possivel atualizar o cartao."
        }

        return false
    }

    func deleteCard(_ card: Card) async {
        do {
            try await deleteCardUseCase(id: card.id)
            await load()
        } catch DomainError.cardNotFound {
            errorMessage = "Cartao nao encontrado."
        } catch {
            errorMessage = "Nao foi possivel excluir o cartao."
        }
    }
}

struct DeckDetailSummary: Equatable, Sendable {
    let totalCards: Int
    let cardsAvailableToStudy: Int
}

#if DEBUG
extension DeckDetailViewModel {
    static func preview(
        deck: Deck? = nil,
        cards: [Card]? = nil,
        summary: DeckDetailSummary? = nil,
        isLoading: Bool = false,
        errorMessage: String? = nil
    ) -> DeckDetailViewModel {
        let previewDeck = deck ?? PreviewFixtures.languageDeck
        let previewCards = cards ?? PreviewFixtures.cards.filter { $0.deckID == previewDeck.id }
        let factory = PreviewUseCaseFactory()
        let viewModel = factory.makeDeckDetailViewModel(deckID: previewDeck.id)
        viewModel.deck = previewDeck
        viewModel.cards = previewCards
        viewModel.summary = summary ?? PreviewFixtures.detailSummary(for: previewCards)
        viewModel.isLoading = isLoading
        viewModel.errorMessage = errorMessage
        return viewModel
    }
}
#endif
