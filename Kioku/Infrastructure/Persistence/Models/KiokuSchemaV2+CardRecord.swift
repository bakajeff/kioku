import Foundation
import SwiftData

extension KiokuSchemaV2 {
    @Model
    final class CardRecord {
        var id: UUID = UUID()
        var deckID: UUID = UUID()
        var front: String = ""
        var back: String = ""
        /// The front's formatting as JSON-encoded `RichText`, or `nil` when it has none.
        /// `front` keeps the plain text for search and for stores written before formatting.
        var frontRuns: Data? = nil
        /// The back's formatting, stored like `frontRuns`.
        var backRuns: Data? = nil
        var createdAt: Date = Date(timeIntervalSince1970: 0)
        var updatedAt: Date = Date(timeIntervalSince1970: 0)
        var dueDate: Date = Date(timeIntervalSince1970: 0)
        var lastReviewDate: Date? = nil
        var stability: Double = 0
        var difficulty: Double = 0
        var learningStateRawValue: Int = LearningState.new.rawValue
        var learningStep: Int? = nil
        var reviewCount: Int = 0
        var lapseCount: Int = 0

        var deck: DeckRecord? = nil

        init(
            id: UUID = UUID(),
            deckID: UUID = UUID(),
            front: String = "",
            back: String = "",
            frontRuns: Data? = nil,
            backRuns: Data? = nil,
            createdAt: Date = Date(timeIntervalSince1970: 0),
            updatedAt: Date = Date(timeIntervalSince1970: 0),
            dueDate: Date = Date(timeIntervalSince1970: 0),
            lastReviewDate: Date? = nil,
            stability: Double = 0,
            difficulty: Double = 0,
            learningStateRawValue: Int = LearningState.new.rawValue,
            learningStep: Int? = nil,
            reviewCount: Int = 0,
            lapseCount: Int = 0,
            deck: DeckRecord? = nil
        ) {
            self.id = id
            self.deckID = deckID
            self.front = front
            self.back = back
            self.frontRuns = frontRuns
            self.backRuns = backRuns
            self.createdAt = createdAt
            self.updatedAt = updatedAt
            self.dueDate = dueDate
            self.lastReviewDate = lastReviewDate
            self.stability = stability
            self.difficulty = difficulty
            self.learningStateRawValue = learningStateRawValue
            self.learningStep = learningStep
            self.reviewCount = reviewCount
            self.lapseCount = lapseCount
            self.deck = deck
        }
    }
}
