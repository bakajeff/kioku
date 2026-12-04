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
        let validatedName = try Deck.validatedName(name)

        let date = clock.now
        let deck = Deck(
            id: uuidGenerator.generate(),
            name: validatedName,
            speechLanguage: speechLanguage,
            createdAt: date,
            updatedAt: date
        )

        try await repository.save(deck)
        return deck
    }
}
