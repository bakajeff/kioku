import Foundation
import SwiftData

@MainActor
final class AppContainer {
    private let modelContainer: ModelContainer
    let createDeck: CreateDeck
    let getDeck: GetDeck
    let listDecks: ListDecks
    let updateDeck: UpdateDeck
    let deleteDeck: DeleteDeck
    let createCard: CreateCard
    let listCards: ListCards
    let updateCard: UpdateCard
    let deleteCard: DeleteCard
    let getCardDetails: GetCardDetails
    let reviewCard: ReviewCard
    let buildStudyQueue: BuildStudyQueue
    let summarizeDecks: SummarizeDecks
    let voiceCatalog: SystemVoiceCatalog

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

    func makeStudySession(deckID: UUID? = nil) -> StudySession {
        StudySession(
            buildStudyQueue: buildStudyQueue,
            reviewCard: reviewCard,
            clock: clock,
            deckID: deckID
        )
    }

    func makeStudyViewModel(deckID: UUID? = nil) -> StudyViewModel {
        StudyViewModel(
            session: makeStudySession(deckID: deckID),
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

    convenience init() throws {
        try self.init(modelContainer: ModelContainerFactory.make())
    }
}
