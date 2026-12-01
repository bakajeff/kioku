import Foundation

nonisolated protocol CardRepository: Sendable {
    func save(_ card: Card) async throws
    func card(id: UUID) async throws -> Card?
    func allCards() async throws -> [Card]
    func cards(deckID: UUID) async throws -> [Card]
    func delete(id: UUID) async throws
}
