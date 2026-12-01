import Foundation

nonisolated struct DeckSummary: Equatable, Sendable {
    static let empty = DeckSummary(totalCards: 0, cardsAvailableToStudy: 0)

    let totalCards: Int
    let cardsAvailableToStudy: Int
}

extension DeckSummary {
    nonisolated init(cards: [Card], now: Date, builder: StudyQueueBuilder = StudyQueueBuilder()) {
        self.init(
            totalCards: cards.count,
            cardsAvailableToStudy: cards.count(where: { builder.isDue($0, now: now) })
        )
    }
}
