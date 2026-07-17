import Foundation

struct ListDecks: Sendable {
    private let repository: any DeckRepository

    init(repository: any DeckRepository) {
        self.repository = repository
    }

    func callAsFunction() async throws -> [Deck] {
        let decks = try await repository.allDecks()

        return decks
            .filter { !$0.isArchived }
            .sorted {
                $0.name.localizedStandardCompare($1.name) == .orderedAscending
            }
    }
}
