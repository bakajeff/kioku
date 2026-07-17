import SwiftData

@MainActor
final class AppContainer {
    let modelContainer: ModelContainer
    let createDeck: CreateDeck
    let listDecks: ListDecks

    private let deckRepository: SwiftDataDeckRepository
    private let clock: SystemClock
    private let uuidGenerator: SystemUUIDGenerator

    init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer

        let modelContext = ModelContext(modelContainer)
        let deckRepository = SwiftDataDeckRepository(modelContext: modelContext)
        let clock = SystemClock()
        let uuidGenerator = SystemUUIDGenerator()

        self.deckRepository = deckRepository
        self.clock = clock
        self.uuidGenerator = uuidGenerator
        createDeck = CreateDeck(
            repository: deckRepository,
            clock: clock,
            uuidGenerator: uuidGenerator
        )
        listDecks = ListDecks(repository: deckRepository)
    }

    convenience init() throws {
        try self.init(modelContainer: ModelContainerFactory.make())
    }
}
