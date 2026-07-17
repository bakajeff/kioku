import Foundation
import SwiftData

@Model
final class CardRecord {
    var id: UUID = UUID()
    var deckID: UUID = UUID()
    var front: String = ""
    var back: String = ""
    var createdAt: Date = Date(timeIntervalSince1970: 0)
    var updatedAt: Date = Date(timeIntervalSince1970: 0)

    var deck: DeckRecord? = nil

    init(
        id: UUID = UUID(),
        deckID: UUID = UUID(),
        front: String = "",
        back: String = "",
        createdAt: Date = Date(timeIntervalSince1970: 0),
        updatedAt: Date = Date(timeIntervalSince1970: 0),
        deck: DeckRecord? = nil
    ) {
        self.id = id
        self.deckID = deckID
        self.front = front
        self.back = back
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.deck = deck
    }
}
