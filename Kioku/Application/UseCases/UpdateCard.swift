import Foundation

struct UpdateCard: Sendable {
    private let repository: any CardRepository
    private let clock: any Clock

    init(repository: any CardRepository, clock: any Clock) {
        self.repository = repository
        self.clock = clock
    }

    func callAsFunction(id: UUID, front: String, back: String) async throws -> Card {
        guard let existingCard = try await repository.card(id: id) else {
            throw DomainError.cardNotFound
        }

        let trimmedFront = front.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedBack = back.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedFront.isEmpty else {
            throw DomainError.emptyCardFront
        }

        let updatedCard = Card(
            id: existingCard.id,
            deckID: existingCard.deckID,
            front: trimmedFront,
            back: trimmedBack,
            createdAt: existingCard.createdAt,
            updatedAt: clock.now,
            scheduling: existingCard.scheduling
        )

        try await repository.save(updatedCard)
        return updatedCard
    }
}
