import Foundation

struct GetDeck: Sendable {
    private let repository: any DeckRepository

    init(repository: any DeckRepository) {
        self.repository = repository
    }

    func callAsFunction(id: UUID) async throws -> Deck {
        guard let deck = try await repository.deck(id: id) else {
            throw DomainError.deckNotFound
        }

        return deck
    }
}
