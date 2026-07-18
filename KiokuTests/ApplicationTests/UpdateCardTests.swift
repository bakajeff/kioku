import Foundation
import Testing
@testable import Kioku

struct UpdateCardTests {
    @Test func updatesCardText() async throws {
        let existingCard = makeCard(idValue: 1, deckID: makeDeck(idValue: 1, name: "Japanese").id, front: "Old", back: "Back")
        let repository = InMemoryCardRepository(cards: [existingCard])
        let updateCard = UpdateCard(repository: repository, clock: FixedClock(now: Date(timeIntervalSince1970: 9_000)))

        let updatedCard = try await updateCard(id: existingCard.id, front: "New", back: "Updated")

        #expect(updatedCard.front == "New")
        #expect(updatedCard.back == "Updated")
        #expect(await repository.card(id: existingCard.id) == updatedCard)
    }

    @Test func preservesIdentityDeckAndCreatedAt() async throws {
        let createdAt = Date(timeIntervalSince1970: 1_800)
        let updatedAt = Date(timeIntervalSince1970: 9_000)
        let existingCard = makeCard(idValue: 1, deckID: makeDeck(idValue: 1, name: "Japanese").id, front: "Old", createdAt: createdAt)
        let updateCard = UpdateCard(
            repository: InMemoryCardRepository(cards: [existingCard]),
            clock: FixedClock(now: updatedAt)
        )

        let updatedCard = try await updateCard(id: existingCard.id, front: "New", back: "")

        #expect(updatedCard.id == existingCard.id)
        #expect(updatedCard.deckID == existingCard.deckID)
        #expect(updatedCard.createdAt == createdAt)
        #expect(updatedCard.updatedAt == updatedAt)
        #expect(updatedCard.scheduling == existingCard.scheduling)
    }

    @Test func trimsText() async throws {
        let existingCard = makeCard(idValue: 1, deckID: makeDeck(idValue: 1, name: "Japanese").id, front: "Old")
        let updateCard = UpdateCard(
            repository: InMemoryCardRepository(cards: [existingCard]),
            clock: FixedClock(now: Date(timeIntervalSince1970: 9_000))
        )

        let updatedCard = try await updateCard(id: existingCard.id, front: " New \n", back: " Back ")

        #expect(updatedCard.front == "New")
        #expect(updatedCard.back == "Back")
    }

    @Test func rejectsEmptyFront() async throws {
        let existingCard = makeCard(idValue: 1, deckID: makeDeck(idValue: 1, name: "Japanese").id, front: "Old")
        let updateCard = UpdateCard(
            repository: InMemoryCardRepository(cards: [existingCard]),
            clock: FixedClock(now: Date(timeIntervalSince1970: 9_000))
        )

        await #expect(throws: DomainError.emptyCardFront) {
            try await updateCard(id: existingCard.id, front: "  ", back: "Back")
        }
    }

    @Test func rejectsMissingCard() async throws {
        let updateCard = UpdateCard(
            repository: InMemoryCardRepository(),
            clock: FixedClock(now: Date(timeIntervalSince1970: 9_000))
        )

        await #expect(throws: DomainError.cardNotFound) {
            try await updateCard(id: UUID(), front: "New", back: "Back")
        }
    }
}
