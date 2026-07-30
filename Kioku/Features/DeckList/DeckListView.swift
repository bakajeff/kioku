import SwiftUI

struct DeckListView: View {
    @State var viewModel: DeckListViewModel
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
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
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
            .confirmationDialog(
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

#Preview {
    let repository = InMemoryPreviewDeckRepository()
    let cardRepository = InMemoryPreviewCardRepository()
    let createDeck = CreateDeck(
        repository: repository,
        clock: SystemClock(),
        uuidGenerator: SystemUUIDGenerator()
    )
    let listDecks = ListDecks(repository: repository)
    let updateDeck = UpdateDeck(repository: repository, clock: SystemClock())
    let deleteDeck = DeleteDeck(repository: repository)

    DeckListView(viewModel: DeckListViewModel(
        createDeck: createDeck,
        listDecks: listDecks,
        listCards: ListCards(deckRepository: repository, cardRepository: cardRepository),
        buildStudyQueue: BuildStudyQueue(
            deckRepository: repository,
            cardRepository: cardRepository,
            clock: SystemClock()
        ),
        updateDeck: updateDeck,
        deleteDeck: deleteDeck
    )) { deck in
        let clock = SystemClock()
        let uuidGenerator = SystemUUIDGenerator()
        let buildStudyQueue = BuildStudyQueue(
            deckRepository: repository,
            cardRepository: cardRepository,
            clock: clock
        )
        let reviewCard = ReviewCard(
            cardRepository: cardRepository,
            reviewHistoryRepository: InMemoryPreviewReviewHistoryRepository(),
            schedulingEngine: PreviewSchedulingEngine(),
            clock: clock,
            uuidGenerator: uuidGenerator
        )

        return DeckDetailView(
            viewModel: DeckDetailViewModel(
                deckID: deck.id,
                getDeck: GetDeck(repository: repository),
                createCard: CreateCard(
                    deckRepository: repository,
                    cardRepository: cardRepository,
                    clock: clock,
                    uuidGenerator: uuidGenerator
                ),
                listCards: ListCards(deckRepository: repository, cardRepository: cardRepository),
                buildStudyQueue: buildStudyQueue,
                updateCard: UpdateCard(repository: cardRepository, clock: clock),
                deleteCard: DeleteCard(repository: cardRepository)
            )
        ) {
            StudyViewModel(
                session: StudySession(
                    buildStudyQueue: buildStudyQueue,
                    reviewCard: reviewCard,
                    deckID: deck.id
                ),
                speechSynthesizer: PreviewSpeechSynthesizer()
            )
        } makeCardDetailsViewModel: { card in
            CardDetailsViewModel(
                cardID: card.id,
                getCardDetails: GetCardDetails(
                    deckRepository: repository,
                    cardRepository: cardRepository,
                    reviewHistoryRepository: InMemoryPreviewReviewHistoryRepository(),
                    clock: clock
                )
            )
        }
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

    func delete(id: UUID) {
        decks[id] = nil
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

private actor InMemoryPreviewReviewHistoryRepository: ReviewHistoryRepository {
    private var reviews: [UUID: Review] = [:]

    func save(_ review: Review) {
        reviews[review.id] = review
    }

    func review(id: UUID) -> Review? {
        reviews[id]
    }

    func reviews(cardID: UUID) -> [Review] {
        reviews.values
            .filter { $0.cardID == cardID }
            .sortedByReviewChronology()
    }
}

private struct PreviewSchedulingEngine: SchedulingEngine {
    func schedule(
        state: SchedulingState,
        rating: ReviewRating,
        reviewedAt: Date
    ) -> SchedulingResult {
        SchedulingResult(
            state: SchedulingState(
                dueDate: reviewedAt.addingTimeInterval(86_400),
                lastReviewDate: reviewedAt,
                stability: max(state.stability, 1),
                difficulty: max(state.difficulty, 1),
                learningState: .review,
                learningStep: nil
            )
        )
    }
}

@MainActor
private final class PreviewSpeechSynthesizer: SpeechSynthesizer {
    func speak(_ text: String) {}

    func stop() {}
}
