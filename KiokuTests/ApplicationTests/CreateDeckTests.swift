import Foundation
import Testing
@testable import Kioku

struct CreateDeckTests {
    @Test func createsDeckWithValidData() async throws {
        let uuid = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
        let date = Date(timeIntervalSince1970: 1_800)
        let repository = InMemoryDeckRepository()
        let createDeck = CreateDeck(
            repository: repository,
            clock: FixedClock(now: date),
            uuidGenerator: FixedUUIDGenerator(uuid: uuid)
        )

        let deck = try await createDeck(name: "Japanese", speechLanguage: .japaneseJapan)

        #expect(
            deck == Deck(
                id: uuid,
                name: "Japanese",
                speechLanguage: .japaneseJapan,
                createdAt: date,
                updatedAt: date,
                isArchived: false
            )
        )
    }

    @Test func trimsDeckName() async throws {
        let createDeck = makeUseCase()

        let deck = try await createDeck(name: "  Japanese  \n")

        #expect(deck.name == "Japanese")
    }

    @Test func usesPortugueseAsDefaultSpeechLanguage() async throws {
        let deck = try await makeUseCase()(name: "General")

        #expect(deck.speechLanguage == .portugueseBrazil)
    }

    @Test func rejectsEmptyName() async throws {
        let createDeck = makeUseCase()

        await #expect(throws: DomainError.emptyDeckName) {
            try await createDeck(name: "   ")
        }
    }

    @Test func usesInjectedUUID() async throws {
        let uuid = UUID(uuidString: "00000000-0000-0000-0000-0000000000AA")!
        let createDeck = makeUseCase(uuid: uuid)

        let deck = try await createDeck(name: "Japanese")

        #expect(deck.id == uuid)
    }

    @Test func usesInjectedDate() async throws {
        let date = Date(timeIntervalSince1970: 3_600)
        let createDeck = makeUseCase(date: date)

        let deck = try await createDeck(name: "Japanese")

        #expect(deck.createdAt == date)
        #expect(deck.updatedAt == date)
    }

    @Test func savesDeckInRepository() async throws {
        let uuid = UUID(uuidString: "00000000-0000-0000-0000-0000000000BB")!
        let repository = InMemoryDeckRepository()
        let createDeck = CreateDeck(
            repository: repository,
            clock: FixedClock(now: Date(timeIntervalSince1970: 5_400)),
            uuidGenerator: FixedUUIDGenerator(uuid: uuid)
        )

        let createdDeck = try await createDeck(name: "Japanese")
        let savedDeck = await repository.deck(id: uuid)

        #expect(savedDeck == createdDeck)
    }

    @Test func usesSameDateForCreatedAtAndUpdatedAt() async throws {
        let createDeck = makeUseCase()

        let deck = try await createDeck(name: "Japanese")

        #expect(deck.createdAt == deck.updatedAt)
    }

    private func makeUseCase(
        uuid: UUID = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!,
        date: Date = Date(timeIntervalSince1970: 1_800)
    ) -> CreateDeck {
        CreateDeck(
            repository: InMemoryDeckRepository(),
            clock: FixedClock(now: date),
            uuidGenerator: FixedUUIDGenerator(uuid: uuid)
        )
    }
}
