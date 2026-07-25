import SwiftUI

struct DeckDetailView: View {
    @State var viewModel: DeckDetailViewModel
    @State private var editorState: CardEditorState?
    let makeStudyViewModel: () -> StudyViewModel
    let makeCardDetailsViewModel: (Card) -> CardDetailsViewModel

    var body: some View {
        Group {
            List {
                Section {
                    deckSummary
                }

                if viewModel.cards.isEmpty {
                    emptyCardsSection
                } else {
                    cardListSection
                }
            }
        }
        .navigationTitle(viewModel.deck?.name ?? "Baralho")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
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

    private var deckSummary: some View {
        Group {
            LabeledContent {
                Text(cardCountText(viewModel.summary.totalCards))
                    .foregroundStyle(.secondary)
            } label: {
                Label("Cartoes", systemImage: "rectangle.stack")
            }

            LabeledContent {
                Text(studyCountText(viewModel.summary.cardsAvailableToStudy))
                    .foregroundStyle(.secondary)
            } label: {
                Label("Para estudar", systemImage: studyCountIcon)
            }

            if viewModel.summary.cardsAvailableToStudy > 0 {
                NavigationLink {
                    StudyView(viewModel: makeStudyViewModel())
                } label: {
                    Label("Estudar agora", systemImage: "play.fill")
                        .font(.headline)
                        .foregroundStyle(.tint)
                }
                .accessibilityIdentifier("deckDetail.study")
                .accessibilityHint("Inicia uma sessao de estudo para este baralho")
            }
        }
    }

    private var emptyCardsSection: some View {
        Section {
            ContentUnavailableView {
                Label("Nenhum cartao", systemImage: "rectangle.stack.badge.plus")
            } description: {
                Text("Use o botao adicionar para criar o primeiro cartao.")
            }
            .frame(maxWidth: .infinity, minHeight: 220)
            .accessibilityIdentifier("deckDetail.empty")
        } footer: {
            Text("Depois de criar cartoes, eles aparecerao aqui.")
        }
    }

    private var cardListSection: some View {
        Section {
            ForEach(viewModel.cards) { card in
                NavigationLink {
                    CardDetailsView(viewModel: makeCardDetailsViewModel(card))
                } label: {
                    cardRow(card)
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
        } header: {
            Text("Cartoes")
        }
    }

    private func cardRow(_ card: Card) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(card.front)
                .font(.headline)
                .foregroundStyle(.primary)
                .lineLimit(2)

            if !card.back.isEmpty {
                Text(card.back)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
    }

    private var studyCountIcon: String {
        viewModel.summary.cardsAvailableToStudy == 0 ? "checkmark.circle" : "play.circle"
    }

    private func cardCountText(_ count: Int) -> String {
        count == 1 ? "1 cartao" : "\(count) cartoes"
    }

    private func studyCountText(_ count: Int) -> String {
        count == 0 ? "Tudo em dia" : "\(count) para estudar"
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
