import Foundation
import Testing
@testable import Kioku

struct UpdateDeckTests {
    @Test func updatesDeckName() async throws {
        let existingDeck = makeDeck(idValue: 1, name: "Old")
        let repository = InMemoryDeckRepository(decks: [existingDeck])
        let updateDeck = UpdateDeck(repository: repository, clock: FixedClock(now: Date(timeIntervalSince1970: 9_000)))

        let updatedDeck = try await updateDeck(id: existingDeck.id, name: "New")

        #expect(updatedDeck.name == "New")
        #expect(await repository.deck(id: existingDeck.id) == updatedDeck)
    }

    @Test func preservesIdentityCreatedAtAndArchiveState() async throws {
        let createdAt = Date(timeIntervalSince1970: 1_800)
        let updatedAt = Date(timeIntervalSince1970: 9_000)
        let existingDeck = Deck(
            id: makeDeck(idValue: 1, name: "Japanese").id,
            name: "Old",
            speechLanguage: .japaneseJapan,
            createdAt: createdAt,
            updatedAt: Date(timeIntervalSince1970: 3_600),
            isArchived: true
        )
        let updateDeck = UpdateDeck(
            repository: InMemoryDeckRepository(decks: [existingDeck]),
            clock: FixedClock(now: updatedAt)
        )

        let updatedDeck = try await updateDeck(id: existingDeck.id, name: "New")

        #expect(updatedDeck.id == existingDeck.id)
        #expect(updatedDeck.createdAt == createdAt)
        #expect(updatedDeck.updatedAt == updatedAt)
        #expect(updatedDeck.isArchived)
        #expect(updatedDeck.speechLanguage == .japaneseJapan)
    }

    @Test func updatesSpeechLanguage() async throws {
        let existingDeck = makeDeck(idValue: 1, name: "Japanese")
        let updateDeck = UpdateDeck(
            repository: InMemoryDeckRepository(decks: [existingDeck]),
            clock: FixedClock(now: Date(timeIntervalSince1970: 9_000))
        )

        let updatedDeck = try await updateDeck(
            id: existingDeck.id,
            name: "Japanese",
            speechLanguage: .japaneseJapan
        )

        #expect(updatedDeck.speechLanguage == .japaneseJapan)
    }

    @Test func trimsName() async throws {
        let existingDeck = makeDeck(idValue: 1, name: "Old")
        let updateDeck = UpdateDeck(
            repository: InMemoryDeckRepository(decks: [existingDeck]),
            clock: FixedClock(now: Date(timeIntervalSince1970: 9_000))
        )

        let updatedDeck = try await updateDeck(id: existingDeck.id, name: " New \n")

        #expect(updatedDeck.name == "New")
    }

    @Test func rejectsEmptyName() async throws {
        let existingDeck = makeDeck(idValue: 1, name: "Old")
        let updateDeck = UpdateDeck(
            repository: InMemoryDeckRepository(decks: [existingDeck]),
            clock: FixedClock(now: Date(timeIntervalSince1970: 9_000))
        )

        await #expect(throws: DomainError.emptyDeckName) {
            try await updateDeck(id: existingDeck.id, name: "  ")
        }
    }

    @Test func rejectsMissingDeck() async throws {
        let updateDeck = UpdateDeck(
            repository: InMemoryDeckRepository(),
            clock: FixedClock(now: Date(timeIntervalSince1970: 9_000))
        )

        await #expect(throws: DomainError.deckNotFound) {
            try await updateDeck(id: UUID(), name: "New")
        }
    }
}
