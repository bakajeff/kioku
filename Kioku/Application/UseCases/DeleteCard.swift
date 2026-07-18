import Foundation

struct DeleteCard: Sendable {
    private let repository: any CardRepository

    init(repository: any CardRepository) {
        self.repository = repository
    }

    func callAsFunction(id: UUID) async throws {
        guard try await repository.card(id: id) != nil else {
            throw DomainError.cardNotFound
        }

        try await repository.delete(id: id)
    }
}
