import Foundation

nonisolated struct Card: Equatable, Identifiable, Sendable {
    let id: UUID
    let deckID: UUID
    let front: String
    let back: String
    let createdAt: Date
    let updatedAt: Date
    var scheduling: SchedulingState

    init(
        id: UUID,
        deckID: UUID,
        front: String,
        back: String,
        createdAt: Date,
        updatedAt: Date,
        scheduling: SchedulingState? = nil
    ) {
        self.id = id
        self.deckID = deckID
        self.front = front
        self.back = back
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.scheduling = scheduling ?? .new(dueDate: createdAt)
    }

    /// The front and back with surrounding whitespace removed, which is how cards are stored.
    /// A card needs a front; its back may be empty.
    static func validatedContent(front: String, back: String) throws -> (front: String, back: String) {
        let trimmedFront = front.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedFront.isEmpty else {
            throw DomainError.emptyCardFront
        }
        return (trimmedFront, back.trimmingCharacters(in: .whitespacesAndNewlines))
    }
}
