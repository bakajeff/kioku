import SwiftUI

struct DeckListView: View {
    @State var viewModel: DeckListViewModel
    var loadsOnAppear = true
    let makeDeckDetailView: (Deck) -> DeckDetailView
    let makeStudyViewModel: (Deck?) -> StudyViewModel

    @State private var searchText = ""
    @State private var isCreatingDeck = false
    @State private var deckBeingEdited: Deck?
    @State private var studySession: StudySessionRoute?

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Decks")
                .toolbar { toolbarContent }
                .searchable(text: $searchText, prompt: "Search Decks")
                .refreshable {
                    await viewModel.loadDecks()
                }
                .sheet(isPresented: $isCreatingDeck) {
                    DeckEditorView(
                        title: "New Deck",
                        name: "",
                        hasNaturalVoice: viewModel.hasNaturalVoice(for:)
                    ) { name, speechLanguage in
                        await viewModel.createDeck(named: name, speechLanguage: speechLanguage)
                    }
                }
                .sheet(item: $deckBeingEdited) { deck in
                    DeckEditorView(
                        title: "Edit Deck",
                        name: deck.name,
                        speechLanguage: deck.speechLanguage,
                        hasNaturalVoice: viewModel.hasNaturalVoice(for:)
                    ) { name, speechLanguage in
                        await viewModel.editDeck(deck, name: name, speechLanguage: speechLanguage)
                    }
                }
                .fullScreenCover(item: $studySession, onDismiss: reload) { route in
                    StudyView(viewModel: makeStudyViewModel(route.deck))
                }
                .confirmationDialog(
                    deletionTitle,
                    isPresented: isConfirmingDeletion,
                    titleVisibility: .visible,
                    presenting: viewModel.deckPendingDeletion
                ) { deck in
                    Button("Delete Deck", role: .destructive) {
                        Task {
                            await viewModel.confirmDeleteDeck(deck)
                        }
                    }
                } message: { _ in
                    Text("All of its cards and review history will also be deleted. This can’t be undone.")
                }
                .localizedErrorAlert(viewModel.errorMessage) {
                    viewModel.errorMessage = nil
                }
                .task {
                    guard loadsOnAppear else {
                        return
                    }

                    await viewModel.loadDecks()
                }
        }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading && viewModel.decks.isEmpty {
            ProgressView()
                .accessibilityIdentifier("deckList.loading")
        } else if viewModel.decks.isEmpty {
            ContentUnavailableView {
                Label("No Decks", systemImage: "rectangle.stack")
            } description: {
                Text("Decks hold the cards you want to remember.")
            } actions: {
                Button("New Deck") {
                    isCreatingDeck = true
                }
                .buttonStyle(.glassProminent)
            }
            .accessibilityIdentifier("deckList.empty")
        } else {
            List {
                ForEach(filteredDecks) { deck in
                    NavigationLink {
                        makeDeckDetailView(deck)
                    } label: {
                        DeckRow(deck: deck, summary: viewModel.summary(for: deck))
                    }
                    .swipeActions(edge: .leading) {
                        if viewModel.summary(for: deck).cardsAvailableToStudy > 0 {
                            Button {
                                studySession = StudySessionRoute(deck: deck)
                            } label: {
                                Label("Study", systemImage: "play.fill")
                            }
                            .tint(.accentColor)
                        }
                    }
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            viewModel.requestDeleteDeck(deck)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }

                        Button {
                            deckBeingEdited = deck
                        } label: {
                            Label("Edit", systemImage: "pencil")
                        }
                    }
                    .contextMenu {
                        deckActions(for: deck)
                    }
                }
            }
            .overlay {
                if filteredDecks.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                }
            }
        }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Button {
                isCreatingDeck = true
            } label: {
                Label("New Deck", systemImage: "plus")
            }
            .disabled(viewModel.isLoading)
        }

        if !viewModel.decks.isEmpty {
            ToolbarItem(placement: .status) {
                Text(dueCountText)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .sharedBackgroundVisibility(.hidden)

            ToolbarSpacer(.flexible, placement: .bottomBar)

            ToolbarItem(placement: .bottomBar) {
                Button {
                    studySession = StudySessionRoute(deck: nil)
                } label: {
                    Label("Study All", systemImage: "play.fill")
                }
                .buttonStyle(.glassProminent)
                .disabled(totalDueCount == 0)
                .accessibilityIdentifier("deckList.studyAll")
            }
        }
    }

    @ViewBuilder
    private func deckActions(for deck: Deck) -> some View {
        if viewModel.summary(for: deck).cardsAvailableToStudy > 0 {
            Button {
                studySession = StudySessionRoute(deck: deck)
            } label: {
                Label("Study", systemImage: "play")
            }
        }

        Button {
            deckBeingEdited = deck
        } label: {
            Label("Edit Deck", systemImage: "pencil")
        }

        Divider()

        Button(role: .destructive) {
            viewModel.requestDeleteDeck(deck)
        } label: {
            Label("Delete Deck", systemImage: "trash")
        }
    }

    private var filteredDecks: [Deck] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else {
            return viewModel.decks
        }

        return viewModel.decks.filter { $0.name.localizedStandardContains(query) }
    }

    private var totalDueCount: Int {
        viewModel.decks.reduce(0) { $0 + viewModel.summary(for: $1).cardsAvailableToStudy }
    }

    private var dueCountText: String {
        totalDueCount == 0
            ? String(localized: "All caught up", comment: "No cards are due in any deck.")
            : String(localized: "\(totalDueCount) cards due", comment: "Number of cards due across all decks.")
    }

    private var deletionTitle: String {
        guard let deck = viewModel.deckPendingDeletion else {
            return ""
        }

        return String(localized: "Delete “\(deck.name)”?", comment: "Title asking to confirm deck deletion.")
    }

    private var isConfirmingDeletion: Binding<Bool> {
        Binding(
            get: { viewModel.deckPendingDeletion != nil },
            set: { isPresented in
                if !isPresented {
                    viewModel.cancelDeleteDeck()
                }
            }
        )
    }

    private func reload() {
        Task {
            await viewModel.loadDecks()
        }
    }
}

/// Identifies a study session started from the deck list; a nil deck studies every deck.
private struct StudySessionRoute: Identifiable {
    let deck: Deck?

    var id: String {
        deck?.id.uuidString ?? "all"
    }
}

private struct DeckRow: View {
    let deck: Deck
    let summary: DeckSummary

    var body: some View {
        HStack {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text(deck.name)
                        .lineLimit(2)

                    Text(cardCountText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            } icon: {
                Image(systemName: "rectangle.stack")
            }

            Spacer(minLength: 8)

            if summary.cardsAvailableToStudy > 0 {
                Text(summary.cardsAvailableToStudy, format: .number)
                    .font(.body.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .contentTransition(.numericText())
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(deck.name))
        .accessibilityValue(Text(accessibilityValue))
    }

    private var cardCountText: String {
        summary.totalCards == 0
            ? String(localized: "No cards", comment: "Empty deck summary.")
            : String(localized: "\(summary.totalCards) cards", comment: "Number of cards in a deck.")
    }

    private var accessibilityValue: String {
        guard summary.cardsAvailableToStudy > 0 else {
            return cardCountText
        }

        return String(
            localized: "\(cardCountText), \(summary.cardsAvailableToStudy) due",
            comment: "Accessibility value for a deck row. Example: 12 cards, 3 due."
        )
    }
}

#if DEBUG
private func previewDeckDetailView(for deck: Deck) -> DeckDetailView {
    let factory = PreviewUseCaseFactory()
    return DeckDetailView(
        viewModel: .preview(
            deck: deck,
            cards: PreviewFixtures.cards.filter { $0.deckID == deck.id }
        ),
        loadsOnAppear: false,
        makeStudyViewModel: { .preview(currentCard: PreviewFixtures.shortCard, totalCount: 2) },
        makeCardDetailsViewModel: { card in
            factory.makeCardDetailsViewModel(cardID: card.id)
        }
    )
}

private func previewStudyViewModel(for deck: Deck?) -> StudyViewModel {
    .preview(currentCard: PreviewFixtures.shortCard, totalCount: 2)
}

#Preview("Deck List - With Decks") {
    DeckListView(
        viewModel: .preview(),
        loadsOnAppear: false,
        makeDeckDetailView: previewDeckDetailView,
        makeStudyViewModel: previewStudyViewModel
    )
}

#Preview("Deck List - Empty") {
    DeckListView(
        viewModel: .preview(decks: []),
        loadsOnAppear: false,
        makeDeckDetailView: previewDeckDetailView,
        makeStudyViewModel: previewStudyViewModel
    )
}

#Preview("Deck List - Many Decks") {
    DeckListView(
        viewModel: .preview(decks: PreviewFixtures.manyDecks),
        loadsOnAppear: false,
        makeDeckDetailView: previewDeckDetailView,
        makeStudyViewModel: previewStudyViewModel
    )
}

#Preview("Deck List - Loading") {
    DeckListView(
        viewModel: .preview(isLoading: true),
        loadsOnAppear: false,
        makeDeckDetailView: previewDeckDetailView,
        makeStudyViewModel: previewStudyViewModel
    )
}

#Preview("Deck List - Error") {
    DeckListView(
        viewModel: .preview(errorMessage: "Unable to load decks."),
        loadsOnAppear: false,
        makeDeckDetailView: previewDeckDetailView,
        makeStudyViewModel: previewStudyViewModel
    )
}
#endif
