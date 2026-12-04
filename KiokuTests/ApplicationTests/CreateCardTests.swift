import Foundation
import Testing
@testable import Kioku

struct CreateCardTests {
    @Test func createsValidCard() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let cardID = UUID(uuidString: "00000000-0000-0000-0000-000000000101")!
        let date = Date(timeIntervalSince1970: 1_800)
        let repository = InMemoryCardRepository()
        let createCard = CreateCard(
            deckRepository: InMemoryDeckRepository(decks: [deck]),
            cardRepository: repository,
            clock: FixedClock(now: date),
            uuidGenerator: FixedUUIDGenerator(uuid: cardID)
        )

        let card = try await createCard(deckID: deck.id, front: "Question", back: "Answer")

        #expect(card == Card(
            id: cardID,
            deckID: deck.id,
            front: "Question",
            back: "Answer",
            createdAt: date,
            updatedAt: date,
            scheduling: .new(dueDate: date)
        ))
        #expect(await repository.card(id: cardID) == card)
    }

    @Test func trimsFrontAndBack() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let createCard = makeUseCase(deck: deck)

        let card = try await createCard(deckID: deck.id, front: "  Question \n", back: "\n Answer  ")

        #expect(card.front == "Question")
        #expect(card.back == "Answer")
    }

    @Test func rejectsEmptyFront() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let createCard = makeUseCase(deck: deck)

        await #expect(throws: DomainError.emptyCardFront) {
            try await createCard(deckID: deck.id, front: " \n ", back: "")
        }
    }

    @Test func allowsEmptyBack() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let createCard = makeUseCase(deck: deck)

        let card = try await createCard(deckID: deck.id, front: "Question", back: "   ")

        #expect(card.back == .empty)
    }

    @Test func rejectsMissingDeck() async throws {
        let createCard = CreateCard(
            deckRepository: InMemoryDeckRepository(),
            cardRepository: InMemoryCardRepository(),
            clock: FixedClock(now: Date(timeIntervalSince1970: 1_800)),
            uuidGenerator: FixedUUIDGenerator(uuid: UUID())
        )

        await #expect(throws: DomainError.deckNotFound) {
            try await createCard(deckID: UUID(), front: "Question", back: "Answer")
        }
    }

    @Test func usesInjectedUUIDAndDate() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let cardID = UUID(uuidString: "00000000-0000-0000-0000-000000000102")!
        let date = Date(timeIntervalSince1970: 7_200)
        let createCard = makeUseCase(deck: deck, cardID: cardID, date: date)

        let card = try await createCard(deckID: deck.id, front: "Question", back: "Answer")

        #expect(card.id == cardID)
        #expect(card.createdAt == date)
        #expect(card.updatedAt == date)
    }

    @Test func createsInitialSchedulingState() async throws {
        let deck = makeDeck(idValue: 1, name: "Japanese")
        let date = Date(timeIntervalSince1970: 7_200)
        let createCard = makeUseCase(deck: deck, date: date)

        let card = try await createCard(deckID: deck.id, front: "Question", back: "Answer")

        #expect(card.scheduling == .new(dueDate: date))
        #expect(card.scheduling.dueDate == date)
        #expect(card.scheduling.learningState == .new)
    }

    private func makeUseCase(
        deck: Deck,
        cardID: UUID = UUID(uuidString: "00000000-0000-0000-0000-000000000101")!,
        date: Date = Date(timeIntervalSince1970: 1_800)
    ) -> CreateCard {
        CreateCard(
            deckRepository: InMemoryDeckRepository(decks: [deck]),
            cardRepository: InMemoryCardRepository(),
            clock: FixedClock(now: date),
            uuidGenerator: FixedUUIDGenerator(uuid: cardID)
        )
    }
}
