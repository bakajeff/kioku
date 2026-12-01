import Foundation

nonisolated protocol ReviewHistoryRepository: Sendable {
    func save(_ review: Review) async throws
    func review(id: UUID) async throws -> Review?

    /// Returns reviews for a card sorted by reviewed date ascending, then ID.
    func reviews(cardID: UUID) async throws -> [Review]
}
