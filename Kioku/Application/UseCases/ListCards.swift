import Foundation

struct ListCards: Sendable {
    private let deckRepository: any DeckRepository
    private let cardRepository: any CardRepository

    init(deckRepository: any DeckRepository, cardRepository: any CardRepository) {
        self.deckRepository = deckRepository
        self.cardRepository = cardRepository
    }

    func callAsFunction(deckID: UUID) async throws -> [Card] {
        guard try await deckRepository.deck(id: deckID) != nil else {
            throw DomainError.deckNotFound
        }

        let cards = try await cardRepository.cards(deckID: deckID)

        return cards.sorted {
            let frontComparison = $0.front.plainText.localizedStandardCompare($1.front.plainText)
            if frontComparison == .orderedSame {
                return $0.createdAt < $1.createdAt
            }

            return frontComparison == .orderedAscending
        }
    }
}
