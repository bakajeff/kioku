import Foundation

nonisolated struct Card: Equatable, Identifiable, Sendable {
    let id: UUID
    let deckID: UUID
    let front: RichText
    let back: RichText
    let createdAt: Date
    let updatedAt: Date
    var scheduling: SchedulingState

    init(
        id: UUID,
        deckID: UUID,
        front: RichText,
        back: RichText,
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
    static func validatedContent(front: RichText, back: RichText) throws -> (front: RichText, back: RichText) {
        let trimmedFront = front.trimmed()
        guard trimmedFront != .empty else {
            throw DomainError.emptyCardFront
        }
        return (trimmedFront, back.trimmed())
    }
}
