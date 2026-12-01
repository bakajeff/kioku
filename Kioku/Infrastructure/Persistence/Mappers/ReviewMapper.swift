import Foundation

nonisolated enum ReviewMapper {
    static func toDomain(_ record: ReviewRecord) throws -> Review {
        guard let rating = ReviewRating(rawValue: record.ratingRawValue) else {
            throw PersistenceMappingError.invalidReviewRatingRawValue(record.ratingRawValue)
        }
        guard let previousLearningState = LearningState(rawValue: record.previousLearningStateRawValue) else {
            throw PersistenceMappingError.invalidLearningStateRawValue(record.previousLearningStateRawValue)
        }
        guard let resultingLearningState = LearningState(rawValue: record.resultingLearningStateRawValue) else {
            throw PersistenceMappingError.invalidLearningStateRawValue(record.resultingLearningStateRawValue)
        }

        return Review(
            id: record.id,
            cardID: record.cardID,
            reviewedAt: record.reviewedAt,
            rating: rating,
            previousScheduling: SchedulingState(
                dueDate: record.previousDueDate,
                lastReviewDate: record.previousLastReviewDate,
                stability: record.previousStability,
                difficulty: record.previousDifficulty,
                learningState: previousLearningState,
                learningStep: record.previousLearningStep,
                reviewCount: record.previousReviewCount,
                lapseCount: record.previousLapseCount
            ),
            resultingScheduling: SchedulingState(
                dueDate: record.resultingDueDate,
                lastReviewDate: record.resultingLastReviewDate,
                stability: record.resultingStability,
                difficulty: record.resultingDifficulty,
                learningState: resultingLearningState,
                learningStep: record.resultingLearningStep,
                reviewCount: record.resultingReviewCount,
                lapseCount: record.resultingLapseCount
            )
        )
    }

    static func toRecord(_ review: Review) -> ReviewRecord {
        ReviewRecord(
            id: review.id,
            cardID: review.cardID,
            reviewedAt: review.reviewedAt,
            ratingRawValue: review.rating.rawValue,
            previousDueDate: review.previousScheduling.dueDate,
            previousLastReviewDate: review.previousScheduling.lastReviewDate,
            previousStability: review.previousScheduling.stability,
            previousDifficulty: review.previousScheduling.difficulty,
            previousLearningStateRawValue: review.previousScheduling.learningState.rawValue,
            previousLearningStep: review.previousScheduling.learningStep,
            previousReviewCount: review.previousScheduling.reviewCount,
            previousLapseCount: review.previousScheduling.lapseCount,
            resultingDueDate: review.resultingScheduling.dueDate,
            resultingLastReviewDate: review.resultingScheduling.lastReviewDate,
            resultingStability: review.resultingScheduling.stability,
            resultingDifficulty: review.resultingScheduling.difficulty,
            resultingLearningStateRawValue: review.resultingScheduling.learningState.rawValue,
            resultingLearningStep: review.resultingScheduling.learningStep,
            resultingReviewCount: review.resultingScheduling.reviewCount,
            resultingLapseCount: review.resultingScheduling.lapseCount
        )
    }

    static func update(_ record: ReviewRecord, with review: Review) {
        record.id = review.id
        record.cardID = review.cardID
        record.reviewedAt = review.reviewedAt
        record.ratingRawValue = review.rating.rawValue
        record.previousDueDate = review.previousScheduling.dueDate
        record.previousLastReviewDate = review.previousScheduling.lastReviewDate
        record.previousStability = review.previousScheduling.stability
        record.previousDifficulty = review.previousScheduling.difficulty
        record.previousLearningStateRawValue = review.previousScheduling.learningState.rawValue
        record.previousLearningStep = review.previousScheduling.learningStep
        record.previousReviewCount = review.previousScheduling.reviewCount
        record.previousLapseCount = review.previousScheduling.lapseCount
        record.resultingDueDate = review.resultingScheduling.dueDate
        record.resultingLastReviewDate = review.resultingScheduling.lastReviewDate
        record.resultingStability = review.resultingScheduling.stability
        record.resultingDifficulty = review.resultingScheduling.difficulty
        record.resultingLearningStateRawValue = review.resultingScheduling.learningState.rawValue
        record.resultingLearningStep = review.resultingScheduling.learningStep
        record.resultingReviewCount = review.resultingScheduling.reviewCount
        record.resultingLapseCount = review.resultingScheduling.lapseCount
    }
}
