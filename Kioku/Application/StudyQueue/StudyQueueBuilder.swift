import Foundation

struct StudyQueueBuilder: Sendable {
    func build(from cards: [Card], now: Date) -> [Card] {
        cards
            .filter { $0.scheduling.dueDate <= now }
            .sorted(by: StudyQueueBuilder.sort)
    }

    private nonisolated static func sort(_ lhs: Card, _ rhs: Card) -> Bool {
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

        let frontComparison = lhs.front.localizedStandardCompare(rhs.front)
        if frontComparison != .orderedSame {
            return frontComparison == .orderedAscending
        }

        return lhs.id.uuidString < rhs.id.uuidString
    }

    private nonisolated static func priority(for learningState: LearningState) -> Int {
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
