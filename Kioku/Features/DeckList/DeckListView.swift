import SwiftUI

struct DeckListView: View {
    @State var viewModel: DeckListViewModel
    let makeDeckDetailViewModel: (Deck) -> DeckDetailViewModel

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.decks.isEmpty {
                    ContentUnavailableView("Nenhum baralho", systemImage: "rectangle.stack")
                } else {
                    List(viewModel.decks) { deck in
                        NavigationLink {
                            DeckDetailView(viewModel: makeDeckDetailViewModel(deck))
                        } label: {
                            Text(deck.name)
                        }
                    }
                }
            }
            .navigationTitle("Baralhos")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        Task {
                            await viewModel.createSampleDeck()
                        }
                    } label: {
                        Label("Criar baralho", systemImage: "plus")
                    }
                }
            }
            .overlay {
                if viewModel.isLoading {
                    ProgressView()
                }
            }
            .alert(
                "Erro",
                isPresented: Binding(
                    get: { viewModel.errorMessage != nil },
                    set: { isPresented in
                        if !isPresented {
                            viewModel.errorMessage = nil
                        }
                    }
                )
            ) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
            .task {
                await viewModel.loadDecks()
            }
        }
    }
}

#Preview {
    let repository = InMemoryPreviewDeckRepository()
    let cardRepository = InMemoryPreviewCardRepository()
    let createDeck = CreateDeck(
        repository: repository,
        clock: SystemClock(),
        uuidGenerator: SystemUUIDGenerator()
    )
    let listDecks = ListDecks(repository: repository)

    DeckListView(viewModel: DeckListViewModel(createDeck: createDeck, listDecks: listDecks)) { deck in
        DeckDetailViewModel(
            deckID: deck.id,
            getDeck: GetDeck(repository: repository),
            createCard: CreateCard(
                deckRepository: repository,
                cardRepository: cardRepository,
                clock: SystemClock(),
                uuidGenerator: SystemUUIDGenerator()
            ),
            listCards: ListCards(deckRepository: repository, cardRepository: cardRepository),
            updateCard: UpdateCard(repository: cardRepository, clock: SystemClock()),
            deleteCard: DeleteCard(repository: cardRepository)
        )
    }
}

private actor InMemoryPreviewDeckRepository: DeckRepository {
    private var decks: [UUID: Deck] = [:]

    func save(_ deck: Deck) {
        decks[deck.id] = deck
    }

    func deck(id: UUID) -> Deck? {
        decks[id]
    }

    func allDecks() -> [Deck] {
        Array(decks.values)
    }
}

private actor InMemoryPreviewCardRepository: CardRepository {
    private var cards: [UUID: Card] = [:]

    func save(_ card: Card) {
        cards[card.id] = card
    }

    func card(id: UUID) -> Card? {
        cards[id]
    }

    func allCards() -> [Card] {
        Array(cards.values)
    }

    func cards(deckID: UUID) -> [Card] {
        cards.values.filter { $0.deckID == deckID }
    }

    func delete(id: UUID) {
        cards[id] = nil
    }
}
