import Foundation

nonisolated protocol CardRepository: Sendable {
    func save(_ card: Card) async throws
    func card(id: UUID) async throws -> Card?
    func allCards() async throws -> [Card]
    func cards(deckID: UUID) async throws -> [Card]
    /// Counts a deck's cards without loading them. When `dueBy` is given, only cards due on or
    /// before that date are counted, the same rule as `StudyQueueBuilder.isDue`.
    func countCards(deckID: UUID, dueBy date: Date?) async throws -> Int
    func delete(id: UUID) async throws
}
