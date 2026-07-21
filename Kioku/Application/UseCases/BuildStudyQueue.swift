import Foundation

struct BuildStudyQueue: Sendable {
    private let deckRepository: any DeckRepository
    private let cardRepository: any CardRepository
    private let clock: any Clock
    private let builder: StudyQueueBuilder

    init(
        deckRepository: any DeckRepository,
        cardRepository: any CardRepository,
        clock: any Clock,
        builder: StudyQueueBuilder = StudyQueueBuilder()
    ) {
        self.deckRepository = deckRepository
        self.cardRepository = cardRepository
        self.clock = clock
        self.builder = builder
    }

    func callAsFunction(deckID: UUID? = nil) async throws -> [Card] {
        let cards: [Card]
        if let deckID {
            guard try await deckRepository.deck(id: deckID) != nil else {
                throw DomainError.deckNotFound
            }
            cards = try await cardRepository.cards(deckID: deckID)
        } else {
            cards = try await cardRepository.allCards()
        }

        return builder.build(from: cards, now: clock.now)
    }
}
