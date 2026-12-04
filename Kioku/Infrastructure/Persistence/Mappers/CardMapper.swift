import Foundation

nonisolated enum CardMapper {
    static func toDomain(_ record: CardRecord) throws -> Card {
        guard let learningState = LearningState(rawValue: record.learningStateRawValue) else {
            throw PersistenceMappingError.invalidLearningStateRawValue(record.learningStateRawValue)
        }

        return Card(
            id: record.id,
            deckID: record.deckID,
            front: RichText(record.front),
            back: RichText(record.back),
            createdAt: record.createdAt,
            updatedAt: record.updatedAt,
            scheduling: SchedulingState(
                dueDate: record.dueDate,
                lastReviewDate: record.lastReviewDate,
                stability: record.stability,
                difficulty: record.difficulty,
                learningState: learningState,
                learningStep: record.learningStep,
                reviewCount: record.reviewCount,
                lapseCount: record.lapseCount
            )
        )
    }

    static func toRecord(_ card: Card) -> CardRecord {
        let record = CardRecord()
        update(record, with: card)
        return record
    }

    static func update(_ record: CardRecord, with card: Card) {
        record.id = card.id
        record.deckID = card.deckID
        record.front = card.front.plainText
        record.back = card.back.plainText
        record.createdAt = card.createdAt
        record.updatedAt = card.updatedAt
        record.dueDate = card.scheduling.dueDate
        record.lastReviewDate = card.scheduling.lastReviewDate
        record.stability = card.scheduling.stability
        record.difficulty = card.scheduling.difficulty
        record.learningStateRawValue = card.scheduling.learningState.rawValue
        record.learningStep = card.scheduling.learningStep
        record.reviewCount = card.scheduling.reviewCount
        record.lapseCount = card.scheduling.lapseCount
    }
}
