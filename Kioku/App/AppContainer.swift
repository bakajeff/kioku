import Foundation
import SwiftData

@MainActor
final class AppContainer {
    private let modelContainer: ModelContainer
    private let createDeck: CreateDeck
    private let getDeck: GetDeck
    private let listDecks: ListDecks
    private let updateDeck: UpdateDeck
    private let deleteDeck: DeleteDeck
    private let createCard: CreateCard
    private let listCards: ListCards
    private let updateCard: UpdateCard
    private let deleteCard: DeleteCard
    private let getCardDetails: GetCardDetails
    private let reviewCard: ReviewCard
    private let buildStudyQueue: BuildStudyQueue
    private let summarizeDecks: SummarizeDecks
    private let voiceCatalog: SystemVoiceCatalog

    private let deckRepository: SwiftDataDeckRepository
    private let cardRepository: SwiftDataCardRepository
    private let reviewHistoryRepository: SwiftDataReviewHistoryRepository
    private let reviewTransaction: SwiftDataReviewTransaction
    private let schedulingEngine: FSRSSchedulingEngine
    private let speechSynthesizer: AppleSpeechSynthesizer
    private let clock: SystemClock
    private let uuidGenerator: SystemUUIDGenerator

    init(modelContainer: ModelContainer) throws {
        self.modelContainer = modelContainer

        let modelContext = ModelContext(modelContainer)
        let deckRepository = SwiftDataDeckRepository(modelContext: modelContext)
        let cardRepository = SwiftDataCardRepository(modelContext: modelContext)
        let reviewHistoryRepository = SwiftDataReviewHistoryRepository(modelContext: modelContext)
        let reviewTransaction = SwiftDataReviewTransaction(modelContext: modelContext)
        let schedulingEngine = FSRSSchedulingEngine(configuration: try SchedulerConfiguration())
        let speechSynthesizer = AppleSpeechSynthesizer()
        let voiceCatalog = SystemVoiceCatalog()
        let clock = SystemClock()
        let uuidGenerator = SystemUUIDGenerator()

        self.deckRepository = deckRepository
        self.cardRepository = cardRepository
        self.reviewHistoryRepository = reviewHistoryRepository
        self.reviewTransaction = reviewTransaction
        self.schedulingEngine = schedulingEngine
        self.speechSynthesizer = speechSynthesizer
        self.voiceCatalog = voiceCatalog
        self.clock = clock
        self.uuidGenerator = uuidGenerator
        createDeck = CreateDeck(
            repository: deckRepository,
            clock: clock,
            uuidGenerator: uuidGenerator
        )
        getDeck = GetDeck(repository: deckRepository)
        listDecks = ListDecks(repository: deckRepository)
        updateDeck = UpdateDeck(repository: deckRepository, clock: clock)
        deleteDeck = DeleteDeck(repository: deckRepository)
        createCard = CreateCard(
            deckRepository: deckRepository,
            cardRepository: cardRepository,
            clock: clock,
            uuidGenerator: uuidGenerator
        )
        listCards = ListCards(deckRepository: deckRepository, cardRepository: cardRepository)
        updateCard = UpdateCard(repository: cardRepository, clock: clock)
        deleteCard = DeleteCard(repository: cardRepository)
        getCardDetails = GetCardDetails(
            deckRepository: deckRepository,
            cardRepository: cardRepository,
            reviewHistoryRepository: reviewHistoryRepository,
            clock: clock
        )
        reviewCard = ReviewCard(
            cardRepository: cardRepository,
            reviewTransaction: reviewTransaction,
            schedulingEngine: schedulingEngine,
            clock: clock,
            uuidGenerator: uuidGenerator
        )
        summarizeDecks = SummarizeDecks(cardRepository: cardRepository, clock: clock)
        buildStudyQueue = BuildStudyQueue(
            deckRepository: deckRepository,
            cardRepository: cardRepository,
            clock: clock
        )
    }

    convenience init() throws {
        try self.init(modelContainer: ModelContainerFactory.make())
    }
}

// MARK: - ViewModelFactory

extension AppContainer: ViewModelFactory {
    func makeDeckListViewModel() -> DeckListViewModel {
        DeckListViewModel(
            createDeck: createDeck,
            listDecks: listDecks,
            summarizeDecks: summarizeDecks,
            updateDeck: updateDeck,
            deleteDeck: deleteDeck,
            voiceCatalog: voiceCatalog
        )
    }

    func makeDeckDetailViewModel(deckID: UUID) -> DeckDetailViewModel {
        DeckDetailViewModel(
            deckID: deckID,
            getDeck: getDeck,
            createCard: createCard,
            listCards: listCards,
            summarizeDecks: summarizeDecks,
            updateCard: updateCard,
            deleteCard: deleteCard
        )
    }

    func makeCardDetailsViewModel(cardID: UUID) -> CardDetailsViewModel {
        CardDetailsViewModel(cardID: cardID, getCardDetails: getCardDetails)
    }

    func makeStudyViewModel(deckID: UUID?) -> StudyViewModel {
        StudyViewModel(
            session: StudySession(
                buildStudyQueue: buildStudyQueue,
                reviewCard: reviewCard,
                clock: clock,
                deckID: deckID
            ),
            previewReviewRatings: PreviewReviewRatings(
                schedulingEngine: schedulingEngine,
                clock: clock
            ),
            clock: clock,
            speakCardFront: SpeakCardFront(
                deckRepository: deckRepository,
                speechSynthesizer: speechSynthesizer
            )
        )
    }
}
