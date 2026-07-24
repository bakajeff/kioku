import Foundation
import Observation

@MainActor
@Observable
final class DeckListViewModel {
    private let createDeck: CreateDeck
    private let listDecks: ListDecks
    private let updateDeck: UpdateDeck
    private let deleteDeck: DeleteDeck

    private(set) var decks: [Deck] = []
    var errorMessage: String?
    private(set) var isLoading = false
    private(set) var deckPendingDeletion: Deck?

    init(
        createDeck: CreateDeck,
        listDecks: ListDecks,
        updateDeck: UpdateDeck,
        deleteDeck: DeleteDeck
    ) {
        self.createDeck = createDeck
        self.listDecks = listDecks
        self.updateDeck = updateDeck
        self.deleteDeck = deleteDeck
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
            errorMessage = "Nao foi possivel carregar os baralhos."
        }
    }

    func createSampleDeck() async {
        guard !isLoading else {
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            _ = try await createDeck(name: "Novo baralho")
            try await refreshDecks()
            errorMessage = nil
        } catch DomainError.emptyDeckName {
            errorMessage = "Informe um nome para o baralho."
        } catch {
            errorMessage = "Nao foi possivel criar o baralho."
        }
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
            errorMessage = "Informe um nome para o baralho."
        } catch DomainError.deckNotFound {
            errorMessage = "Baralho nao encontrado."
        } catch {
            errorMessage = "Nao foi possivel renomear o baralho."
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
            errorMessage = "Baralho nao encontrado."
        } catch {
            errorMessage = "Nao foi possivel excluir o baralho."
        }
    }

    private func refreshDecks() async throws {
        decks = try await listDecks()
    }
}
