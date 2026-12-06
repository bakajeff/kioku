import Foundation

/// Builds the view model for each screen, so screens never assemble use cases themselves.
///
/// The app gives it the live dependencies and previews the in-memory ones, so both build their
/// use cases the same way. Screens receive it through their initializer rather than the
/// environment: the compiler then guarantees it exists, with no placeholder default to fall back
/// on by mistake.
@MainActor
struct ViewModelFactory {
    let dependencies: AppDependencies

    func makeDeckListViewModel() -> DeckListViewModel {
        DeckListViewModel(
            createDeck: CreateDeck(
                repository: dependencies.deckRepository,
                clock: dependencies.clock,
                uuidGenerator: dependencies.uuidGenerator
            ),
            listDecks: ListDecks(repository: dependencies.deckRepository),
            summarizeDecks: summarizeDecks,
            updateDeck: UpdateDeck(repository: dependencies.deckRepository, clock: dependencies.clock),
            deleteDeck: DeleteDeck(repository: dependencies.deckRepository),
            voiceCatalog: dependencies.voiceCatalog
        )
    }

    func makeDeckDetailViewModel(deckID: UUID) -> DeckDetailViewModel {
        DeckDetailViewModel(
            deckID: deckID,
            getDeck: GetDeck(repository: dependencies.deckRepository),
            createCard: CreateCard(
                deckRepository: dependencies.deckRepository,
                cardRepository: dependencies.cardRepository,
                clock: dependencies.clock,
                uuidGenerator: dependencies.uuidGenerator
            ),
            listCards: ListCards(
                deckRepository: dependencies.deckRepository,
                cardRepository: dependencies.cardRepository
            ),
            summarizeDecks: summarizeDecks,
            updateCard: UpdateCard(repository: dependencies.cardRepository, clock: dependencies.clock),
            deleteCard: DeleteCard(repository: dependencies.cardRepository),
            updateDeck: UpdateDeck(repository: dependencies.deckRepository, clock: dependencies.clock),
            deleteDeck: DeleteDeck(repository: dependencies.deckRepository),
            voiceCatalog: dependencies.voiceCatalog
        )
    }

    func makeCardDetailsViewModel(cardID: UUID) -> CardDetailsViewModel {
        CardDetailsViewModel(
            cardID: cardID,
            getCardDetails: GetCardDetails(
                deckRepository: dependencies.deckRepository,
                cardRepository: dependencies.cardRepository,
                reviewHistoryRepository: dependencies.reviewHistoryRepository
            ),
            updateCard: UpdateCard(repository: dependencies.cardRepository, clock: dependencies.clock)
        )
    }

    /// A nil deck studies the due cards of every deck.
    func makeStudyViewModel(deckID: UUID?) -> StudyViewModel {
        StudyViewModel(
            session: StudySession(
                buildStudyQueue: BuildStudyQueue(
                    deckRepository: dependencies.deckRepository,
                    cardRepository: dependencies.cardRepository,
                    clock: dependencies.clock
                ),
                reviewCard: ReviewCard(
                    cardRepository: dependencies.cardRepository,
                    reviewTransaction: dependencies.reviewTransaction,
                    schedulingEngine: dependencies.schedulingEngine,
                    clock: dependencies.clock,
                    uuidGenerator: dependencies.uuidGenerator
                ),
                clock: dependencies.clock,
                deckID: deckID
            ),
            previewReviewRatings: PreviewReviewRatings(
                schedulingEngine: dependencies.schedulingEngine,
                clock: dependencies.clock
            ),
            clock: dependencies.clock,
            speakCardFront: SpeakCardFront(
                deckRepository: dependencies.deckRepository,
                speechSynthesizer: dependencies.speechSynthesizer
            )
        )
    }

    private var summarizeDecks: SummarizeDecks {
        SummarizeDecks(cardRepository: dependencies.cardRepository, clock: dependencies.clock)
    }
}
