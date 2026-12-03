import OSLog
import SwiftUI

@main
struct KiokuApp: App {
    private let container: Result<AppContainer, any Error>

    init() {
        container = Result { try AppContainer() }

        if case .failure(let error) = container {
            // The app can't work without its store, so this is logged as a fault.
            Logger.app.fault("Opening local storage failed: \(String(reflecting: type(of: error)), privacy: .public) \(error, privacy: .private)")
        }
    }

    var body: some Scene {
        WindowGroup {
            switch container {
            case .success(let container):
                AppRootView(container: container)
            case .failure:
                StartupErrorView()
            }
        }
    }
}

private struct AppRootView: View {
    let container: AppContainer

    @AppStorage("onboarding.hasCompleted") private var hasCompletedOnboarding = false

    var body: some View {
        deckList
            .sheet(isPresented: isPresentingOnboarding) {
                OnboardingView {
                    hasCompletedOnboarding = true
                }
                .interactiveDismissDisabled()
            }
    }

    private var deckList: some View {
        DeckListView(viewModel: DeckListViewModel(
            createDeck: container.createDeck,
            listDecks: container.listDecks,
            summarizeDecks: container.summarizeDecks,
            updateDeck: container.updateDeck,
            deleteDeck: container.deleteDeck,
            voiceCatalog: container.voiceCatalog
        )) { deck in
            deckDetail(for: deck)
        } makeStudyViewModel: { deck in
            container.makeStudyViewModel(deckID: deck?.id)
        }
    }

    private func deckDetail(for deck: Deck) -> DeckDetailView {
        DeckDetailView(
            viewModel: DeckDetailViewModel(
                deckID: deck.id,
                getDeck: container.getDeck,
                createCard: container.createCard,
                listCards: container.listCards,
                summarizeDecks: container.summarizeDecks,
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

    private var isPresentingOnboarding: Binding<Bool> {
        Binding(
            get: { !hasCompletedOnboarding },
            set: { isPresented in
                if !isPresented {
                    hasCompletedOnboarding = true
                }
            }
        )
    }
}
