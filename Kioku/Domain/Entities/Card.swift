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
}
