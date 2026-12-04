import Foundation

struct UpdateDeck: Sendable {
    private let repository: any DeckRepository
    private let clock: any Clock

    init(repository: any DeckRepository, clock: any Clock) {
        self.repository = repository
        self.clock = clock
    }

    /// Updates the deck name and, when given, its reading language.
    func callAsFunction(
        id: UUID,
        name: String,
        speechLanguage: SpeechLanguage? = nil
    ) async throws -> Deck {
        guard let existingDeck = try await repository.deck(id: id) else {
            throw DomainError.deckNotFound
        }

        let validatedName = try Deck.validatedName(name)

        let updatedDeck = Deck(
            id: existingDeck.id,
            name: validatedName,
            speechLanguage: speechLanguage ?? existingDeck.speechLanguage,
            createdAt: existingDeck.createdAt,
            updatedAt: clock.now
        )

        try await repository.save(updatedDeck)
        return updatedDeck
    }
}
