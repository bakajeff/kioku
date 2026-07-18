import SwiftData
import SwiftUI

@main
struct KiokuApp: App {
    private let container: AppContainer

    init() {
        do {
            container = try AppContainer()
        } catch {
            fatalError("Failed to initialize app container: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            DeckListView(viewModel: DeckListViewModel(
                createDeck: container.createDeck,
                listDecks: container.listDecks
            )) { deck in
                DeckDetailViewModel(
                    deckID: deck.id,
                    getDeck: container.getDeck,
                    createCard: container.createCard,
                    listCards: container.listCards,
                    updateCard: container.updateCard,
                    deleteCard: container.deleteCard
                )
            }
            .modelContainer(container.modelContainer)
        }
    }
}
