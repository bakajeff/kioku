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

        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            throw DomainError.emptyDeckName
        }

        let updatedDeck = Deck(
            id: existingDeck.id,
            name: trimmedName,
            speechLanguage: speechLanguage ?? existingDeck.speechLanguage,
            createdAt: existingDeck.createdAt,
            updatedAt: clock.now,
            isArchived: existingDeck.isArchived
        )

        try await repository.save(updatedDeck)
        return updatedDeck
    }
}
