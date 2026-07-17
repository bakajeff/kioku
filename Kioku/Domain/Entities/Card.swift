import Foundation

struct Card: Equatable, Identifiable, Sendable {
    let id: UUID
    let deckID: UUID
    let front: String
    let back: String
    let createdAt: Date
    let updatedAt: Date
}
