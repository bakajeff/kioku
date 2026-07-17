import Foundation

struct Deck: Equatable, Identifiable, Sendable {
    let id: UUID
    let name: String
    let createdAt: Date
    let updatedAt: Date
    let isArchived: Bool
}
