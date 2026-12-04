import Foundation

nonisolated struct StudyQueueBuilder: Sendable {
    func build(from cards: [Card], now: Date) -> [Card] {
        cards
            .filter { isDue($0, now: now) }
            .sorted(by: StudyQueueBuilder.sort)
    }

    func isDue(_ card: Card, now: Date) -> Bool {
        card.scheduling.dueDate <= now
    }

    private static func sort(_ lhs: Card, _ rhs: Card) -> Bool {
        let lhsPriority = priority(for: lhs.scheduling.learningState)
        let rhsPriority = priority(for: rhs.scheduling.learningState)
        if lhsPriority != rhsPriority {
            return lhsPriority < rhsPriority
        }

        if lhs.scheduling.dueDate != rhs.scheduling.dueDate {
            return lhs.scheduling.dueDate < rhs.scheduling.dueDate
        }

        if lhs.createdAt != rhs.createdAt {
            return lhs.createdAt < rhs.createdAt
        }

        let frontComparison = lhs.front.plainText.localizedStandardCompare(rhs.front.plainText)
        if frontComparison != .orderedSame {
            return frontComparison == .orderedAscending
        }

        return lhs.id.uuidString < rhs.id.uuidString
    }

    private static func priority(for learningState: LearningState) -> Int {
        switch learningState {
        case .learning:
            0
        case .relearning:
            1
        case .review:
            2
        case .new:
            3
        }
    }
}
