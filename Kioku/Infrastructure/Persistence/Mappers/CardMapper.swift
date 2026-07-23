import Foundation

enum CardMapper {
    static func toDomain(_ record: CardRecord) throws -> Card {
        guard let learningState = LearningState(rawValue: record.learningStateRawValue) else {
            throw PersistenceMappingError.invalidLearningStateRawValue(record.learningStateRawValue)
        }

        return Card(
            id: record.id,
            deckID: record.deckID,
            front: record.front,
            back: record.back,
            createdAt: record.createdAt,
            updatedAt: record.updatedAt,
            scheduling: SchedulingState(
                dueDate: record.dueDate,
                lastReviewDate: record.lastReviewDate,
                stability: record.stability,
                difficulty: record.difficulty,
                learningState: learningState,
                learningStep: record.learningStep
            )
        )
    }

    static func toRecord(_ card: Card) -> CardRecord {
        CardRecord(
            id: card.id,
            deckID: card.deckID,
            front: card.front,
            back: card.back,
            createdAt: card.createdAt,
            updatedAt: card.updatedAt,
            dueDate: card.scheduling.dueDate,
            lastReviewDate: card.scheduling.lastReviewDate,
            stability: card.scheduling.stability,
            difficulty: card.scheduling.difficulty,
            learningStateRawValue: card.scheduling.learningState.rawValue,
            learningStep: card.scheduling.learningStep
        )
    }

    static func update(_ record: CardRecord, with card: Card) {
        record.id = card.id
        record.deckID = card.deckID
        record.front = card.front
        record.back = card.back
        record.createdAt = card.createdAt
        record.updatedAt = card.updatedAt
        record.dueDate = card.scheduling.dueDate
        record.lastReviewDate = card.scheduling.lastReviewDate
        record.stability = card.scheduling.stability
        record.difficulty = card.scheduling.difficulty
        record.learningStateRawValue = card.scheduling.learningState.rawValue
        record.learningStep = card.scheduling.learningStep
    }
}
