nonisolated protocol ReviewTransaction: Sendable {
    func commit(card: Card, review: Review) async throws
}
