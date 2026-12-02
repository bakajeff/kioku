import SwiftUI

struct DeckDetailView: View {
    @State var viewModel: DeckDetailViewModel
    var loadsOnAppear = true
    let makeStudyViewModel: () -> StudyViewModel
    let makeCardDetailsViewModel: (Card) -> CardDetailsViewModel

    @State private var searchText = ""
    @State private var editorState: CardEditorState?
    @State private var isStudying = false

    var body: some View {
        content
            .navigationTitle(viewModel.deck?.name ?? "")
            .toolbar { toolbarContent }
            .searchable(text: $searchText, prompt: "Search Cards")
            .sheet(item: $editorState) { state in
                CardEditorView(
                    title: state.title,
                    front: state.card?.front ?? "",
                    back: state.card?.back ?? ""
                ) { front, back in
                    switch state {
                    case .creating:
                        await viewModel.createCard(front: front, back: back)
                    case .editing(let card):
                        await viewModel.updateCard(card, front: front, back: back)
                    }
                }
            }
            .fullScreenCover(isPresented: $isStudying, onDismiss: reload) {
                StudyView(viewModel: makeStudyViewModel())
            }
            .localizedErrorAlert(viewModel.errorMessage) {
                viewModel.errorMessage = nil
            }
            .task {
                guard loadsOnAppear else {
                    return
                }

                await viewModel.load()
            }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading && viewModel.deck == nil {
            ProgressView()
                .accessibilityIdentifier("deckDetail.loading")
        } else if viewModel.cards.isEmpty {
            ContentUnavailableView {
                Label("No Cards", systemImage: "rectangle.on.rectangle")
            } description: {
                Text("Add a card with a question on the front and the answer on the back.")
            } actions: {
                Button("New Card") {
                    editorState = .creating
                }
                .buttonStyle(.glassProminent)
            }
            .accessibilityIdentifier("deckDetail.empty")
        } else {
            List {
                ForEach(filteredCards) { card in
                    NavigationLink {
                        CardDetailsView(viewModel: makeCardDetailsViewModel(card))
                    } label: {
                        CardRow(card: card)
                    }
                    .accessibilityIdentifier("deckDetail.card.\(card.id.uuidString)")
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            delete(card)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }

                        Button {
                            editorState = .editing(card)
                        } label: {
                            Label("Edit", systemImage: "pencil")
                        }
                    }
                    .contextMenu {
                        Button {
                            editorState = .editing(card)
                        } label: {
                            Label("Edit Card", systemImage: "pencil")
                        }

                        Divider()

                        Button(role: .destructive) {
                            delete(card)
                        } label: {
                            Label("Delete Card", systemImage: "trash")
                        }
                    }
                }
            }
            .overlay {
                if filteredCards.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                }
            }
        }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Button {
                editorState = .creating
            } label: {
                Label("New Card", systemImage: "plus")
            }
            .disabled(viewModel.deck == nil)
        }

        if !viewModel.cards.isEmpty {
            ToolbarItem(placement: .status) {
                Text(statusText)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .sharedBackgroundVisibility(.hidden)

            ToolbarSpacer(.flexible, placement: .bottomBar)

            ToolbarItem(placement: .bottomBar) {
                Button {
                    isStudying = true
                } label: {
                    Label("Study", systemImage: "play.fill")
                }
                .buttonStyle(.glassProminent)
                .disabled(viewModel.summary.cardsAvailableToStudy == 0)
                .accessibilityIdentifier("deckDetail.study")
            }
        }
    }

    private var filteredCards: [Card] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else {
            return viewModel.cards
        }

        return viewModel.cards.filter {
            $0.front.localizedStandardContains(query) || $0.back.localizedStandardContains(query)
        }
    }

    private var statusText: String {
        let summary = viewModel.summary
        guard summary.cardsAvailableToStudy > 0 else {
            return String(
                localized: "\(summary.totalCards) cards · All caught up",
                comment: "Deck status when no cards are due. Example: 12 cards · All caught up."
            )
        }

        return String(
            localized: "\(summary.totalCards) cards · \(summary.cardsAvailableToStudy) due",
            comment: "Deck status. Example: 12 cards · 3 due."
        )
    }

    private func delete(_ card: Card) {
        Task {
            await viewModel.deleteCard(card)
        }
    }

    private func reload() {
        Task {
            await viewModel.load()
        }
    }
}

private struct CardRow: View {
    let card: Card

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(card.front)
                .lineLimit(2)

            if !card.back.isEmpty {
                Text(card.back)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .accessibilityElement(children: .combine)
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

    var title: LocalizedStringResource {
        switch self {
        case .creating:
            "New Card"
        case .editing:
            "Edit Card"
        }
    }
}

#if DEBUG
#Preview("Deck Detail - Cards Due") {
    NavigationStack {
        DeckDetailView(
            viewModel: .preview(),
            loadsOnAppear: false,
            makeStudyViewModel: { .preview(currentCard: PreviewFixtures.shortCard, totalCount: 2) },
            makeCardDetailsViewModel: { card in
                PreviewUseCaseFactory().makeCardDetailsViewModel(cardID: card.id)
            }
        )
    }
}

#Preview("Deck Detail - Empty") {
    NavigationStack {
        DeckDetailView(
            viewModel: .preview(deck: PreviewFixtures.emptyDeck, cards: []),
            loadsOnAppear: false,
            makeStudyViewModel: { .preview(currentCard: nil, totalCount: 0) },
            makeCardDetailsViewModel: { card in
                PreviewUseCaseFactory().makeCardDetailsViewModel(cardID: card.id)
            }
        )
    }
}

#Preview("Deck Detail - No Cards Due") {
    NavigationStack {
        DeckDetailView(
            viewModel: .preview(deck: PreviewFixtures.languageDeck, cards: [PreviewFixtures.futureCard]),
            loadsOnAppear: false,
            makeStudyViewModel: { .preview(currentCard: nil, totalCount: 0) },
            makeCardDetailsViewModel: { card in
                PreviewUseCaseFactory().makeCardDetailsViewModel(cardID: card.id)
            }
        )
    }
}

#Preview("Deck Detail - Long Content") {
    NavigationStack {
        DeckDetailView(
            viewModel: .preview(
                deck: PreviewFixtures.longNamedDeck,
                cards: [PreviewFixtures.longCard, PreviewFixtures.specialCharactersCard]
            ),
            loadsOnAppear: false,
            makeStudyViewModel: { .preview(currentCard: PreviewFixtures.longCard, totalCount: 2) },
            makeCardDetailsViewModel: { card in
                PreviewUseCaseFactory().makeCardDetailsViewModel(cardID: card.id)
            }
        )
    }
}

#Preview("Deck Detail - Error") {
    NavigationStack {
        DeckDetailView(
            viewModel: .preview(errorMessage: "Unable to load cards."),
            loadsOnAppear: false,
            makeStudyViewModel: { .preview(currentCard: PreviewFixtures.shortCard, totalCount: 2) },
            makeCardDetailsViewModel: { card in
                PreviewUseCaseFactory().makeCardDetailsViewModel(cardID: card.id)
            }
        )
    }
}
#endif
