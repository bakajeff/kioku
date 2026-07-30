import SwiftUI

struct DeckListView: View {
    @State var viewModel: DeckListViewModel
    var loadsOnAppear = true
    let makeDeckDetailView: (Deck) -> DeckDetailView
    @State private var isCreatingDeck = false
    @State private var deckBeingRenamed: Deck?
    @State private var renameDraft = ""

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.decks.isEmpty {
                    ContentUnavailableView {
                        Label("Nenhum baralho", systemImage: "rectangle.stack")
                    } description: {
                        Text("Crie um baralho para começar a estudar.")
                    } actions: {
                        Button {
                            isCreatingDeck = true
                        } label: {
                            Label("Criar baralho", systemImage: "plus")
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(viewModel.isLoading)
                    }
                    .accessibilityIdentifier("deckList.empty")
                } else {
                    List {
                        Section {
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
                                        Label("Excluir", systemImage: "trash")
                                            .labelStyle(.iconOnly)
                                    }

                                    Button {
                                        deckBeingRenamed = deck
                                        renameDraft = deck.name
                                    } label: {
                                        Label("Renomear", systemImage: "pencil")
                                            .labelStyle(.iconOnly)
                                    }
                                }
                            }
                        } header: {
                            Text("Baralhos")
                        }
                    }
                }
            }
            .navigationTitle("Estudar")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        isCreatingDeck = true
                    } label: {
                        Label("Criar baralho", systemImage: "plus")
                    }
                    .disabled(viewModel.isLoading)
                }
            }
            .overlay {
                if viewModel.isLoading {
                    ProgressView()
                }
            }
            .sheet(isPresented: $isCreatingDeck) {
                DeckEditorView(title: "Novo baralho", name: "") { name in
                    await viewModel.createDeck(named: name)
                }
                .presentationDetents([.large])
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
            .alert(
                "Renomear baralho",
                isPresented: Binding(
                    get: { deckBeingRenamed != nil },
                    set: { isPresented in
                        if !isPresented {
                            deckBeingRenamed = nil
                        }
                    }
                )
            ) {
                TextField("Nome", text: $renameDraft)
                Button("Salvar") {
                    guard let deck = deckBeingRenamed else {
                        return
                    }

                    Task {
                        if await viewModel.renameDeck(deck, name: renameDraft) {
                            deckBeingRenamed = nil
                        }
                    }
                }
                Button("Cancelar", role: .cancel) {
                    deckBeingRenamed = nil
                }
            }
            .alert(
                "Excluir baralho?",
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
                Button("Excluir", role: .destructive) {
                    Task {
                        await viewModel.confirmDeleteDeck(deck)
                    }
                }
                Button("Cancelar", role: .cancel) {
                    viewModel.cancelDeleteDeck()
                }
            } message: { deck in
                Text("Todos os cartoes e historico de revisao de \(deck.name) serao excluidos.")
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
                .frame(width: 28)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(deck.name)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(2)

                Text(summaryText(summary))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 12)

            statusIndicator(for: summary)
        }
        .padding(.vertical, 8)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(deck.name), \(cardCountAccessibilityText(summary.totalCards)), \(studyCountAccessibilityText(summary.cardsAvailableToStudy))"
        )
    }

    @ViewBuilder
    private func statusIndicator(for summary: DeckListItemSummary) -> some View {
        if summary.cardsAvailableToStudy == 0 {
            Image(systemName: "checkmark.circle")
                .font(.body)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        } else {
            Text("\(summary.cardsAvailableToStudy)")
                .font(.headline)
                .foregroundStyle(.tint)
                .accessibilityHidden(true)
        }
    }

    private func summaryText(_ summary: DeckListItemSummary) -> String {
        "\(cardCountText(summary.totalCards)) - \(studyCountText(summary.cardsAvailableToStudy))"
    }

    private func cardCountText(_ count: Int) -> String {
        count == 1 ? "1 cartao" : "\(count) cartoes"
    }

    private func studyCountText(_ count: Int) -> String {
        count == 0 ? "Tudo em dia" : "\(count) para estudar"
    }

    private func cardCountAccessibilityText(_ count: Int) -> String {
        count == 1 ? "1 cartao" : "\(count) cartoes"
    }

    private func studyCountAccessibilityText(_ count: Int) -> String {
        count == 0 ? "nenhum cartao disponivel para estudo" : "\(count) cartoes disponiveis para estudo"
    }
}

private struct DeckEditorView: View {
    @Environment(\.dismiss) private var dismiss

    let title: String
    @State private var name: String
    let save: (String) async -> Bool

    init(title: String, name: String, save: @escaping (String) async -> Bool) {
        self.title = title
        _name = State(initialValue: name)
        self.save = save
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Nome", text: $name)
                    .textInputAutocapitalization(.sentences)
                    .submitLabel(.done)
                    .onSubmit {
                        Task {
                            await saveAndDismiss()
                        }
                    }
            }
            .scrollContentBackground(.hidden)
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Label("Cancelar", systemImage: "xmark")
                            .labelStyle(.iconOnly)
                    }
                    .foregroundStyle(.secondary)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        Task {
                            await saveAndDismiss()
                        }
                    } label: {
                        Label("Salvar", systemImage: "checkmark")
                            .labelStyle(.iconOnly)
                    }
                    .foregroundStyle(.tint)
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func saveAndDismiss() async {
        if await save(name) {
            dismiss()
        }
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
        viewModel: .preview(errorMessage: "Nao foi possivel carregar os baralhos."),
        loadsOnAppear: false
    ) { deck in
        previewDeckDetailView(for: deck)
    }
}

