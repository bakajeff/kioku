import Foundation

struct GetCardDetails: Sendable {
    private let deckRepository: any DeckRepository
    private let cardRepository: any CardRepository
    private let reviewHistoryRepository: any ReviewHistoryRepository

    init(
        deckRepository: any DeckRepository,
        cardRepository: any CardRepository,
        reviewHistoryRepository: any ReviewHistoryRepository
    ) {
        self.deckRepository = deckRepository
        self.cardRepository = cardRepository
        self.reviewHistoryRepository = reviewHistoryRepository
    }

    func callAsFunction(cardID: UUID) async throws -> CardDetails {
        guard let card = try await cardRepository.card(id: cardID) else {
            throw DomainError.cardNotFound
        }

        guard let deck = try await deckRepository.deck(id: card.deckID) else {
            throw DomainError.deckNotFound
        }

        return CardDetails(
            card: card,
            deckName: deck.name,
            reviews: try await reviewHistoryRepository.reviews(cardID: cardID)
        )
    }
}
