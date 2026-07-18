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

    func callAsFunction(deckID: UUID, front: String, back: String) async throws -> Card {
        guard try await deckRepository.deck(id: deckID) != nil else {
            throw DomainError.deckNotFound
        }

        let trimmedFront = front.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedBack = back.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedFront.isEmpty else {
            throw DomainError.emptyCardFront
        }

        let date = clock.now
        let card = Card(
            id: uuidGenerator.generate(),
            deckID: deckID,
            front: trimmedFront,
            back: trimmedBack,
            createdAt: date,
            updatedAt: date,
            scheduling: .new(dueDate: date)
        )

        try await cardRepository.save(card)
        return card
    }
}
