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
                listDecks: container.listDecks,
                listCards: container.listCards,
                buildStudyQueue: container.buildStudyQueue,
                updateDeck: container.updateDeck,
                deleteDeck: container.deleteDeck
            )) { deck in
                DeckDetailView(
                    viewModel: DeckDetailViewModel(
                        deckID: deck.id,
                        getDeck: container.getDeck,
                        createCard: container.createCard,
                        listCards: container.listCards,
                        buildStudyQueue: container.buildStudyQueue,
                        updateCard: container.updateCard,
                        deleteCard: container.deleteCard
                    )
                ) {
                    container.makeStudyViewModel(deckID: deck.id)
                } makeCardDetailsViewModel: { card in
                    CardDetailsViewModel(
                        cardID: card.id,
                        getCardDetails: container.getCardDetails
                    )
                }
            }
            .modelContainer(container.modelContainer)
        }
    }
}
