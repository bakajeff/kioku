import Foundation

nonisolated protocol DeckRepository: Sendable {
    func save(_ deck: Deck) async throws
    func deck(id: UUID) async throws -> Deck?
    func allDecks() async throws -> [Deck]
    func delete(id: UUID) async throws
}
