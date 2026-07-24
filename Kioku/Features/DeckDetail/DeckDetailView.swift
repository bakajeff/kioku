import SwiftUI

struct DeckDetailView: View {
    @State var viewModel: DeckDetailViewModel
    @State private var editorState: CardEditorState?
    let makeStudyViewModel: () -> StudyViewModel
    let makeCardDetailsViewModel: (Card) -> CardDetailsViewModel

    var body: some View {
        Group {
            if viewModel.cards.isEmpty {
                ContentUnavailableView("Nenhum cartao", systemImage: "rectangle.stack.badge.plus")
            } else {
                List {
                    ForEach(viewModel.cards) { card in
                        NavigationLink {
                            CardDetailsView(viewModel: makeCardDetailsViewModel(card))
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(card.front)
                                    .font(.headline)
                                if !card.back.isEmpty {
                                    Text(card.back)
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .accessibilityIdentifier("deckDetail.card.\(card.id.uuidString)")
                        .swipeActions {
                            Button {
                                editorState = .editing(card)
                            } label: {
                                Label("Editar", systemImage: "pencil")
                            }
                        }
                    }
                    .onDelete { offsets in
                        let cardsToDelete = offsets.map { viewModel.cards[$0] }
                        Task {
                            for card in cardsToDelete {
                                await viewModel.deleteCard(card)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(viewModel.deck?.name ?? "Baralho")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                NavigationLink {
                    StudyView(viewModel: makeStudyViewModel())
                } label: {
                    Label("Estudar", systemImage: "play.fill")
                }
                .accessibilityIdentifier("deckDetail.study")
            }
            ToolbarItem(placement: .primaryAction) {
                Button {
                    editorState = .creating
                } label: {
                    Label("Criar cartao", systemImage: "plus")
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
        .sheet(item: $editorState) { state in
            CardEditorView(
                title: state.title,
                front: state.card?.front ?? "",
                back: state.card?.back ?? ""
            ) { front, back in
                switch state {
                case .creating:
                    return await viewModel.createCard(front: front, back: back)
                case .editing(let card):
                    return await viewModel.updateCard(card, front: front, back: back)
                }
            }
        }
        .task {
            await viewModel.load()
        }
    }
}

private enum CardEditorState: Identifiable {
    case creating
    case editing(Card)

    var id: String {
        switch self {
        case .creating:
            "creating"
        case .editing(let card):
            card.id.uuidString
        }
    }

    var card: Card? {
        switch self {
        case .creating:
            nil
        case .editing(let card):
            card
        }
    }

    var title: String {
        switch self {
        case .creating:
            "Novo cartao"
        case .editing:
            "Editar cartao"
        }
    }
}
