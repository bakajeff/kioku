import Foundation

struct DeleteDeck: Sendable {
    private let repository: any DeckRepository

    init(repository: any DeckRepository) {
        self.repository = repository
    }

    func callAsFunction(id: UUID) async throws {
        guard try await repository.deck(id: id) != nil else {
            throw DomainError.deckNotFound
        }

        try await repository.delete(id: id)
    }
}
