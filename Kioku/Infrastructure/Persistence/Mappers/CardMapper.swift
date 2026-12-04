import Foundation

nonisolated enum CardMapper {
    static func toDomain(_ record: CardRecord) throws -> Card {
        guard let learningState = LearningState(rawValue: record.learningStateRawValue) else {
            throw PersistenceMappingError.invalidLearningStateRawValue(record.learningStateRawValue)
        }

        return Card(
            id: record.id,
            deckID: record.deckID,
            front: richText(plainText: record.front, runs: record.frontRuns),
            back: richText(plainText: record.back, runs: record.backRuns),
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
        record.frontRuns = encodedRuns(of: card.front)
        record.back = card.back.plainText
        record.backRuns = encodedRuns(of: card.back)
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

    /// The formatted text when runs were stored, otherwise the plain text alone: cards written
    /// before formatting existed, and cards without formatting, have no runs. Runs that no longer
    /// decode fall back to the plain text, so a card never becomes unreadable over its formatting.
    private static func richText(plainText: String, runs: Data?) -> RichText {
        guard let runs, let text = try? JSONDecoder().decode(RichText.self, from: runs) else {
            return RichText(plainText)
        }
        return text
    }

    /// Runs are only stored for formatted text; the plain text column already holds the rest.
    private static func encodedRuns(of text: RichText) -> Data? {
        guard !text.isUnformatted else {
            return nil
        }
        return try? JSONEncoder().encode(text)
    }
}
