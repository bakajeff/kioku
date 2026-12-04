import Foundation

struct UpdateCard: Sendable {
    private let repository: any CardRepository
    private let clock: any Clock

    init(repository: any CardRepository, clock: any Clock) {
        self.repository = repository
        self.clock = clock
    }

    func callAsFunction(id: UUID, front: RichText, back: RichText) async throws -> Card {
        guard let existingCard = try await repository.card(id: id) else {
            throw DomainError.cardNotFound
        }

        let content = try Card.validatedContent(front: front, back: back)

        let updatedCard = Card(
            id: existingCard.id,
            deckID: existingCard.deckID,
            front: content.front,
            back: content.back,
            createdAt: existingCard.createdAt,
            updatedAt: clock.now,
            scheduling: existingCard.scheduling
        )

        try await repository.save(updatedCard)
        return updatedCard
    }
}
