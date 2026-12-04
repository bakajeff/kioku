import Foundation

nonisolated struct Deck: Equatable, Identifiable, Sendable {
    let id: UUID
    let name: String
    let speechLanguage: SpeechLanguage
    let createdAt: Date
    let updatedAt: Date

    init(
        id: UUID,
        name: String,
        speechLanguage: SpeechLanguage = .defaultLanguage,
        createdAt: Date,
        updatedAt: Date
    ) {
        self.id = id
        self.name = name
        self.speechLanguage = speechLanguage
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
