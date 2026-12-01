#if DEBUG
import Foundation

nonisolated struct PreviewClock: Clock {
    let now: Date
}

nonisolated struct PreviewUUIDGenerator: UUIDGenerator {
    let uuid: UUID

    func generate() -> UUID {
        uuid
    }
}

actor PreviewDeckRepository: DeckRepository {
    private var decks: [UUID: Deck]

    init(decks: [Deck]) {
        self.decks = Dictionary(uniqueKeysWithValues: decks.map { ($0.id, $0) })
    }

    func save(_ deck: Deck) {
        decks[deck.id] = deck
    }

    func deck(id: UUID) -> Deck? {
        decks[id]
    }

    func allDecks() -> [Deck] {
        decks.values.sorted { $0.createdAt < $1.createdAt }
    }

    func delete(id: UUID) {
        decks[id] = nil
    }
}

actor PreviewCardRepository: CardRepository {
    private var cards: [UUID: Card]

    init(cards: [Card]) {
        self.cards = Dictionary(uniqueKeysWithValues: cards.map { ($0.id, $0) })
    }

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
        cards.values
            .filter { $0.deckID == deckID }
            .sorted {
                if $0.front != $1.front {
                    return $0.front.localizedStandardCompare($1.front) == .orderedAscending
                }

                return $0.createdAt < $1.createdAt
            }
    }

    func delete(id: UUID) {
        cards[id] = nil
    }
}

actor PreviewReviewHistoryRepository: ReviewHistoryRepository {
    private var reviews: [UUID: Review]

    init(reviews: [Review]) {
        self.reviews = Dictionary(uniqueKeysWithValues: reviews.map { ($0.id, $0) })
    }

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

struct PreviewReviewTransaction: ReviewTransaction {
    let cardRepository: PreviewCardRepository
    let reviewHistoryRepository: PreviewReviewHistoryRepository

    func commit(card: Card, review: Review) async throws {
        await cardRepository.save(card)
        await reviewHistoryRepository.save(review)
    }
}

nonisolated struct PreviewSchedulingEngine: SchedulingEngine {
    func schedule(
        state: SchedulingState,
        rating: ReviewRating,
        reviewedAt: Date
    ) -> SchedulingResult {
        let interval: TimeInterval = switch rating {
        case .again: 300
        case .hard: 86_400
        case .good: 86_400 * 3
        case .easy: 86_400 * 7
        }

        return SchedulingResult(
            state: SchedulingState(
                dueDate: reviewedAt.addingTimeInterval(interval),
                lastReviewDate: reviewedAt,
                stability: max(state.stability, 1),
                difficulty: max(state.difficulty, 1),
                learningState: rating == .again ? .relearning : .review,
                learningStep: rating == .again ? 0 : nil
            )
        )
    }
}

@MainActor
final class PreviewSpeechSynthesizer: SpeechSynthesizer {
    private(set) var spokenText: String?

    func speak(_ text: String, language: SpeechLanguage) {
        spokenText = text
    }

    func stop() {
        spokenText = nil
    }
}

@MainActor
struct PreviewUseCaseFactory {
    let deckRepository: PreviewDeckRepository
    let cardRepository: PreviewCardRepository
    let reviewHistoryRepository: PreviewReviewHistoryRepository
    let clock: PreviewClock
    let uuidGenerator: PreviewUUIDGenerator

    init() {
        self.init(
            decks: PreviewFixtures.decks,
            cards: PreviewFixtures.cards,
            reviews: PreviewFixtures.reviews,
            now: PreviewFixtures.now
        )
    }

    init(decks: [Deck]) {
        self.init(
            decks: decks,
            cards: PreviewFixtures.cards,
            reviews: PreviewFixtures.reviews,
            now: PreviewFixtures.now
        )
    }

    init(
        decks: [Deck],
        cards: [Card],
        reviews: [Review],
        now: Date
    ) {
        deckRepository = PreviewDeckRepository(decks: decks)
        cardRepository = PreviewCardRepository(cards: cards)
        reviewHistoryRepository = PreviewReviewHistoryRepository(reviews: reviews)
        clock = PreviewClock(now: now)
        uuidGenerator = PreviewUUIDGenerator(uuid: UUID(uuidString: "99999999-0000-0000-0000-000000000001")!)
    }

    func makeDeckListViewModel() -> DeckListViewModel {
        DeckListViewModel(
            createDeck: CreateDeck(
                repository: deckRepository,
                clock: clock,
                uuidGenerator: uuidGenerator
            ),
            listDecks: ListDecks(repository: deckRepository),
            summarizeDecks: makeSummarizeDecks(),
            updateDeck: UpdateDeck(repository: deckRepository, clock: clock),
            deleteDeck: DeleteDeck(repository: deckRepository)
        )
    }

    func makeDeckDetailViewModel(deckID: UUID) -> DeckDetailViewModel {
        DeckDetailViewModel(
            deckID: deckID,
            getDeck: GetDeck(repository: deckRepository),
            createCard: CreateCard(
                deckRepository: deckRepository,
                cardRepository: cardRepository,
                clock: clock,
                uuidGenerator: uuidGenerator
            ),
            listCards: ListCards(deckRepository: deckRepository, cardRepository: cardRepository),
            summarizeDecks: makeSummarizeDecks(),
            updateCard: UpdateCard(repository: cardRepository, clock: clock),
            deleteCard: DeleteCard(repository: cardRepository)
        )
    }

    func makeCardDetailsViewModel(cardID: UUID) -> CardDetailsViewModel {
        CardDetailsViewModel(
            cardID: cardID,
            getCardDetails: GetCardDetails(
                deckRepository: deckRepository,
                cardRepository: cardRepository,
                reviewHistoryRepository: reviewHistoryRepository,
                clock: clock
            )
        )
    }

    func makeStudyViewModel(deckID: UUID?) -> StudyViewModel {
        StudyViewModel(
            session: StudySession(
                buildStudyQueue: makeBuildStudyQueue(),
                reviewCard: ReviewCard(
                    cardRepository: cardRepository,
                    reviewTransaction: PreviewReviewTransaction(
                        cardRepository: cardRepository,
                        reviewHistoryRepository: reviewHistoryRepository
                    ),
                    schedulingEngine: PreviewSchedulingEngine(),
                    clock: clock,
                    uuidGenerator: uuidGenerator
                ),
                clock: clock,
                deckID: deckID
            ),
            previewReviewRatings: PreviewReviewRatings(
                schedulingEngine: PreviewSchedulingEngine(),
                clock: clock
            ),
            clock: clock,
            speakCardFront: SpeakCardFront(
                deckRepository: deckRepository,
                speechSynthesizer: PreviewSpeechSynthesizer()
            )
        )
    }

    private func makeSummarizeDecks() -> SummarizeDecks {
        SummarizeDecks(cardRepository: cardRepository, clock: clock)
    }

    private func makeBuildStudyQueue() -> BuildStudyQueue {
        BuildStudyQueue(
            deckRepository: deckRepository,
            cardRepository: cardRepository,
            clock: clock
        )
    }
}
#endif
