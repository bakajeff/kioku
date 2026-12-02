import SwiftUI

struct DeckListView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State var viewModel: DeckListViewModel
    var loadsOnAppear = true
    let makeDeckDetailView: (Deck) -> DeckDetailView
    @State private var isCreatingDeck = false
    @State private var deckBeingRenamed: Deck?
    @State private var renameDraft = ""

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.isLoading && viewModel.decks.isEmpty {
                    ProgressView("Loading Decks")
                        .controlSize(.regular)
                        .accessibilityIdentifier("deckList.loading")
                } else if viewModel.decks.isEmpty {
                    ContentUnavailableView {
                        Label("No Decks", systemImage: "rectangle.stack")
                    } description: {
                        Text("Create a deck to start studying.")
                    } actions: {
                        Button {
                            isCreatingDeck = true
                        } label: {
                            Label("Add Deck", systemImage: "plus")
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(viewModel.isLoading)
                    }
                    .accessibilityIdentifier("deckList.empty")
                } else {
                    List {
                        ForEach(viewModel.decks) { deck in
                            NavigationLink {
                                makeDeckDetailView(deck)
                            } label: {
                                deckRow(deck)
                            }
                            .swipeActions {
                                Button(role: .destructive) {
                                    viewModel.requestDeleteDeck(deck)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                        .labelStyle(.iconOnly)
                                }

                                Button {
                                    deckBeingRenamed = deck
                                    renameDraft = deck.name
                                } label: {
                                    Label("Rename", systemImage: "pencil")
                                        .labelStyle(.iconOnly)
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .disabled(viewModel.isLoading)
            .navigationTitle("Decks")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    if viewModel.isLoading {
                        if !viewModel.decks.isEmpty {
                            ProgressView()
                                .accessibilityLabel("Loading Decks")
                        }
                    } else {
                        Button {
                            isCreatingDeck = true
                        } label: {
                            Label("Add Deck", systemImage: "plus")
                        }
                    }
                }
            }
            .sheet(isPresented: $isCreatingDeck) {
                DeckEditorView(title: "New Deck", name: "") { name, speechLanguage in
                    await viewModel.createDeck(named: name, speechLanguage: speechLanguage)
                }
                .presentationDetents([.large])
            }
            .localizedErrorAlert(viewModel.errorMessage) {
                viewModel.errorMessage = nil
            }
            .alert(
                "Rename Deck",
                isPresented: Binding(
                    get: { deckBeingRenamed != nil },
                    set: { isPresented in
                        if !isPresented {
                            deckBeingRenamed = nil
                        }
                    }
                )
            ) {
                TextField("Name", text: $renameDraft)
                Button("Save") {
                    guard let deck = deckBeingRenamed else {
                        return
                    }

                    Task {
                        if await viewModel.renameDeck(deck, name: renameDraft) {
                            deckBeingRenamed = nil
                        }
                    }
                }
                Button("Cancel", role: .cancel) {
                    deckBeingRenamed = nil
                }
            }
            .alert(
                "Delete Deck?",
                isPresented: Binding(
                    get: { viewModel.deckPendingDeletion != nil },
                    set: { isPresented in
                        if !isPresented {
                            viewModel.cancelDeleteDeck()
                        }
                    }
                ),
                presenting: viewModel.deckPendingDeletion
            ) { deck in
                Button("Delete", role: .destructive) {
                    Task {
                        await viewModel.confirmDeleteDeck(deck)
                    }
                }
                Button("Cancel", role: .cancel) {
                    viewModel.cancelDeleteDeck()
                }
            } message: { deck in
                Text("All cards and review history in \(deck.name) will be deleted.")
            }
            .task {
                guard loadsOnAppear else {
                    return
                }

                await viewModel.loadDecks()
            }
        }
    }

    private func deckRow(_ deck: Deck) -> some View {
        let summary = viewModel.summary(for: deck)

        return HStack(spacing: 12) {
            Image(systemName: "rectangle.stack.fill")
                .font(.title3)
                .foregroundStyle(.tint)
                .frame(width: 40, height: 40)
                .background(
                    Color.accentColor.opacity(0.12),
                    in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                )
                .accessibilityHidden(true)

            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 5) {
                    deckDescription(deck, summary: summary)
                    statusIndicator(for: summary)
                }
            } else {
                deckDescription(deck, summary: summary)

                Spacer(minLength: 12)

                statusIndicator(for: summary)
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(deck.name), \(cardCountAccessibilityText(summary.totalCards)), \(studyCountAccessibilityText(summary.cardsAvailableToStudy))"
        )
    }

    private func deckDescription(_ deck: Deck, summary: DeckSummary) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(deck.name)
                .font(.headline)
                .foregroundStyle(.primary)
                .lineLimit(2)

            Text(deckSubtitle(summary))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }

    @ViewBuilder
    private func statusIndicator(for summary: DeckSummary) -> some View {
        if summary.totalCards == 0 {
            EmptyView()
        } else if summary.cardsAvailableToStudy == 0 {
            Text("Up to date")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .accessibilityHidden(true)
        } else {
            Text(studyCountText(summary.cardsAvailableToStudy))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.tint)
                .lineLimit(1)
                .contentTransition(.numericText())
                .accessibilityHidden(true)
        }
    }

    private func deckSubtitle(_ summary: DeckSummary) -> String {
        guard summary.totalCards > 0 else {
            return String(localized: "No cards yet", comment: "Empty deck summary.")
        }

        return cardCountText(summary.totalCards)
    }

    private func cardCountText(_ count: Int) -> String {
        String(localized: "\(count) cards", comment: "Number of cards in a deck.")
    }

    private func studyCountText(_ count: Int) -> String {
        count == 0
            ? String(localized: "Up to date", comment: "No cards are due for study.")
            : String(localized: "\(count) to study", comment: "Number of cards due for study.")
    }

    private func cardCountAccessibilityText(_ count: Int) -> String {
        String(localized: "\(count) cards", comment: "Accessibility text for number of cards.")
    }

    private func studyCountAccessibilityText(_ count: Int) -> String {
        count == 0
            ? String(localized: "no cards available to study", comment: "Accessibility text when no cards are due.")
            : String(localized: "\(count) cards available to study", comment: "Accessibility text for cards due.")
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
#endif

#Preview("Deck List - With Decks") {
    DeckListView(viewModel: .preview(), loadsOnAppear: false) { deck in
        previewDeckDetailView(for: deck)
    }
}

#Preview("Deck List - Empty") {
    DeckListView(viewModel: .preview(decks: []), loadsOnAppear: false) { deck in
        previewDeckDetailView(for: deck)
    }
}

#Preview("Deck List - Many Decks") {
    DeckListView(viewModel: .preview(decks: PreviewFixtures.manyDecks), loadsOnAppear: false) { deck in
        previewDeckDetailView(for: deck)
    }
}

#Preview("Deck List - Loading") {
    DeckListView(viewModel: .preview(isLoading: true), loadsOnAppear: false) { deck in
        previewDeckDetailView(for: deck)
    }
}

#Preview("Deck List - Error") {
    DeckListView(
        viewModel: .preview(errorMessage: "Unable to load decks."),
        loadsOnAppear: false
    ) { deck in
        previewDeckDetailView(for: deck)
    }
}
