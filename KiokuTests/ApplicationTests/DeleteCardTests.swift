import Foundation
import Testing
@testable import Kioku

struct DeleteCardTests {
    @Test func deletesExistingCard() async throws {
        let card = makeCard(idValue: 1, deckID: makeDeck(idValue: 1, name: "Japanese").id, front: "Question")
        let repository = InMemoryCardRepository(cards: [card])
        let deleteCard = DeleteCard(repository: repository)

        try await deleteCard(id: card.id)

        #expect(await repository.card(id: card.id) == nil)
    }

    @Test func rejectsMissingCard() async throws {
        let deleteCard = DeleteCard(repository: InMemoryCardRepository())

        await #expect(throws: DomainError.cardNotFound) {
            try await deleteCard(id: UUID())
        }
    }
}
