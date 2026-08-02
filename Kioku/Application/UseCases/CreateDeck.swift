import Foundation

struct CreateDeck: Sendable {
    private let repository: any DeckRepository
    private let clock: any Clock
    private let uuidGenerator: any UUIDGenerator

    init(
        repository: any DeckRepository,
        clock: any Clock,
        uuidGenerator: any UUIDGenerator
    ) {
        self.repository = repository
        self.clock = clock
        self.uuidGenerator = uuidGenerator
    }

    func callAsFunction(
        name: String,
        speechLanguage: SpeechLanguage = .defaultLanguage
    ) async throws -> Deck {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            throw DomainError.emptyDeckName
        }

        let date = clock.now
        let deck = Deck(
            id: uuidGenerator.generate(),
            name: trimmedName,
            speechLanguage: speechLanguage,
            createdAt: date,
            updatedAt: date,
            isArchived: false
        )

        try await repository.save(deck)
        return deck
    }
}
