import Foundation
import Observation

@MainActor
@Observable
final class DeckListViewModel {
    private let createDeck: CreateDeck
    private let listDecks: ListDecks

    private(set) var decks: [Deck] = []
    var errorMessage: String?
    private(set) var isLoading = false

    init(createDeck: CreateDeck, listDecks: ListDecks) {
        self.createDeck = createDeck
        self.listDecks = listDecks
    }

    func loadDecks() async {
        isLoading = true
        defer { isLoading = false }

        do {
            decks = try await listDecks()
            errorMessage = nil
        } catch {
            errorMessage = "Nao foi possivel carregar os baralhos."
        }
    }

    func createSampleDeck() async {
        do {
            _ = try await createDeck(name: "Novo baralho")
            await loadDecks()
        } catch DomainError.emptyDeckName {
            errorMessage = "Informe um nome para o baralho."
        } catch {
            errorMessage = "Nao foi possivel criar o baralho."
        }
    }
}
