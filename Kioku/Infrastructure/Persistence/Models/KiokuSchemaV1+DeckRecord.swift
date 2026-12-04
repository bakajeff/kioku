import Foundation
import SwiftData

extension KiokuSchemaV1 {
    @Model
    final class DeckRecord {
        var id: UUID = UUID()
        var name: String = ""
        var speechLanguageCode: String = SpeechLanguage.defaultLanguage.rawValue
        var createdAt: Date = Date(timeIntervalSince1970: 0)
        var updatedAt: Date = Date(timeIntervalSince1970: 0)
        var isArchived: Bool = false

        @Relationship(deleteRule: .cascade, inverse: \CardRecord.deck)
        var cards: [CardRecord]? = nil

        init(
            id: UUID = UUID(),
            name: String = "",
            speechLanguageCode: String = SpeechLanguage.defaultLanguage.rawValue,
            createdAt: Date = Date(timeIntervalSince1970: 0),
            updatedAt: Date = Date(timeIntervalSince1970: 0),
            isArchived: Bool = false,
            cards: [CardRecord]? = nil
        ) {
            self.id = id
            self.name = name
            self.speechLanguageCode = speechLanguageCode
            self.createdAt = createdAt
            self.updatedAt = updatedAt
            self.isArchived = isArchived
            self.cards = cards
        }
    }
}
