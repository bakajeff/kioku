import SwiftUI

struct DeckDetailView: View {
    @State var viewModel: DeckDetailViewModel
    var loadsOnAppear = true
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
        .navigationTitle(viewModel.deck?.name ?? String(localized: "Deck"))
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    editorState = .creating
                } label: {
                    Label("Add Card", systemImage: "plus")
                }
            }
        }
        .overlay {
            if viewModel.isLoading {
                ProgressView()
            }
        }
        .alert(
            "Error",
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
            Text(LocalizedStringKey(viewModel.errorMessage ?? ""))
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
            guard loadsOnAppear else {
                return
            }

            await viewModel.load()
        }
    }

    private var deckSummary: some View {
        Group {
            LabeledContent {
                Text(cardCountText(viewModel.summary.totalCards))
                    .foregroundStyle(.secondary)
            } label: {
                Label("Cards", systemImage: "rectangle.stack")
            }

            LabeledContent {
                Text(studyCountText(viewModel.summary.cardsAvailableToStudy))
                    .foregroundStyle(.secondary)
            } label: {
                Label("To Study", systemImage: studyCountIcon)
            }

            if viewModel.summary.cardsAvailableToStudy > 0 {
                NavigationLink {
                    StudyView(viewModel: makeStudyViewModel())
                } label: {
                    Label("Study Now", systemImage: "play.fill")
                        .font(.headline)
                        .foregroundStyle(.tint)
                }
                .accessibilityIdentifier("deckDetail.study")
                .accessibilityHint("Starts a study session for this deck")
            }
        }
    }

    private var emptyCardsSection: some View {
        Section {
            ContentUnavailableView {
                Label("No Cards", systemImage: "rectangle.stack.badge.plus")
            } description: {
                Text("Use the add button to create your first card.")
            }
            .frame(maxWidth: .infinity, minHeight: 220)
            .accessibilityIdentifier("deckDetail.empty")
        } footer: {
            Text("After you create cards, they will appear here.")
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
                        Label("Edit", systemImage: "pencil")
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
            Text("Cards")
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
        String(localized: "\(count) cards", comment: "Number of cards in a deck.")
    }

    private func studyCountText(_ count: Int) -> String {
        count == 0
            ? String(localized: "All caught up", comment: "No cards are due for study.")
            : String(localized: "\(count) to study", comment: "Number of cards due for study.")
    }
}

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

#Preview("Card Editor - Create Empty") {
    CardEditorView(title: "New Card", front: "", back: "") { _, _ in true }
        .presentationDetents([.medium])
}

#Preview("Card Editor - Edit Long Content") {
    CardEditorView(
        title: "Edit Card",
        front: PreviewFixtures.longCard.front,
        back: PreviewFixtures.longCard.back
    ) { _, _ in true }
    .presentationDetents([.medium])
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
