import Foundation

struct ListDecks: Sendable {
    private let repository: any DeckRepository

    init(repository: any DeckRepository) {
        self.repository = repository
    }

    func callAsFunction() async throws -> [Deck] {
        try await repository.allDecks().sorted {
            $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }
}
