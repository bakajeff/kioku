import SwiftUI

struct DeckListView: View {
    @State var viewModel: DeckListViewModel

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.decks.isEmpty {
                    ContentUnavailableView("Nenhum baralho", systemImage: "rectangle.stack")
                } else {
                    List(viewModel.decks) { deck in
                        Text(deck.name)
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
    let createDeck = CreateDeck(
        repository: repository,
        clock: SystemClock(),
        uuidGenerator: SystemUUIDGenerator()
    )
    let listDecks = ListDecks(repository: repository)

    DeckListView(viewModel: DeckListViewModel(createDeck: createDeck, listDecks: listDecks))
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
