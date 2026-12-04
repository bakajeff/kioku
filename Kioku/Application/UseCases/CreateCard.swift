import Foundation

struct CreateCard: Sendable {
    private let deckRepository: any DeckRepository
    private let cardRepository: any CardRepository
    private let clock: any Clock
    private let uuidGenerator: any UUIDGenerator

    init(
        deckRepository: any DeckRepository,
        cardRepository: any CardRepository,
        clock: any Clock,
        uuidGenerator: any UUIDGenerator
    ) {
        self.deckRepository = deckRepository
        self.cardRepository = cardRepository
        self.clock = clock
        self.uuidGenerator = uuidGenerator
    }

    func callAsFunction(deckID: UUID, front: RichText, back: RichText) async throws -> Card {
        guard try await deckRepository.deck(id: deckID) != nil else {
            throw DomainError.deckNotFound
        }

        let content = try Card.validatedContent(front: front, back: back)

        let date = clock.now
        let card = Card(
            id: uuidGenerator.generate(),
            deckID: deckID,
            front: content.front,
            back: content.back,
            createdAt: date,
            updatedAt: date,
            scheduling: .new(dueDate: date)
        )

        try await cardRepository.save(card)
        return card
    }
}
