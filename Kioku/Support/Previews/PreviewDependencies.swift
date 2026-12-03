#if DEBUG
import Foundation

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
final class PreviewVoiceCatalog: VoiceCatalog {
    var languagesWithNaturalVoice: Set<SpeechLanguage>

    init(languagesWithNaturalVoice: Set<SpeechLanguage> = Set(SpeechLanguage.allCases)) {
        self.languagesWithNaturalVoice = languagesWithNaturalVoice
    }

    func hasNaturalVoice(for language: SpeechLanguage) -> Bool {
        languagesWithNaturalVoice.contains(language)
    }
}

@MainActor
struct PreviewUseCaseFactory: ViewModelFactory {
    let deckRepository: InMemoryDeckRepository
    let cardRepository: InMemoryCardRepository
    let reviewHistoryRepository: InMemoryReviewHistoryRepository
    let clock: FixedClock
    let uuidGenerator: FixedUUIDGenerator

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
        deckRepository = InMemoryDeckRepository(decks: decks)
        cardRepository = InMemoryCardRepository(cards: cards)
        reviewHistoryRepository = InMemoryReviewHistoryRepository(reviews: reviews)
        clock = FixedClock(now: now)
        uuidGenerator = FixedUUIDGenerator(uuid: UUID(uuidString: "99999999-0000-0000-0000-000000000001")!)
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
            deleteDeck: DeleteDeck(repository: deckRepository),
            voiceCatalog: PreviewVoiceCatalog()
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
                    reviewTransaction: InMemoryReviewTransaction(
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
