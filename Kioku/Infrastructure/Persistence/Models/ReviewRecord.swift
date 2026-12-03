import Foundation
import SwiftData

extension KiokuSchemaV1 {
    @Model
    final class ReviewRecord {
        var id: UUID = UUID()
        var cardID: UUID = UUID()
        var reviewedAt: Date = Date(timeIntervalSince1970: 0)
        var ratingRawValue: Int = ReviewRating.good.rawValue

        var previousDueDate: Date = Date(timeIntervalSince1970: 0)
        var previousLastReviewDate: Date? = nil
        var previousStability: Double = 0
        var previousDifficulty: Double = 0
        var previousLearningStateRawValue: Int = LearningState.new.rawValue
        var previousLearningStep: Int? = nil
        var previousReviewCount: Int = 0
        var previousLapseCount: Int = 0

        var resultingDueDate: Date = Date(timeIntervalSince1970: 0)
        var resultingLastReviewDate: Date? = nil
        var resultingStability: Double = 0
        var resultingDifficulty: Double = 0
        var resultingLearningStateRawValue: Int = LearningState.new.rawValue
        var resultingLearningStep: Int? = nil
        var resultingReviewCount: Int = 0
        var resultingLapseCount: Int = 0

        init(
            id: UUID = UUID(),
            cardID: UUID = UUID(),
            reviewedAt: Date = Date(timeIntervalSince1970: 0),
            ratingRawValue: Int = ReviewRating.good.rawValue,
            previousDueDate: Date = Date(timeIntervalSince1970: 0),
            previousLastReviewDate: Date? = nil,
            previousStability: Double = 0,
            previousDifficulty: Double = 0,
            previousLearningStateRawValue: Int = LearningState.new.rawValue,
            previousLearningStep: Int? = nil,
            previousReviewCount: Int = 0,
            previousLapseCount: Int = 0,
            resultingDueDate: Date = Date(timeIntervalSince1970: 0),
            resultingLastReviewDate: Date? = nil,
            resultingStability: Double = 0,
            resultingDifficulty: Double = 0,
            resultingLearningStateRawValue: Int = LearningState.new.rawValue,
            resultingLearningStep: Int? = nil,
            resultingReviewCount: Int = 0,
            resultingLapseCount: Int = 0
        ) {
            self.id = id
            self.cardID = cardID
            self.reviewedAt = reviewedAt
            self.ratingRawValue = ratingRawValue
            self.previousDueDate = previousDueDate
            self.previousLastReviewDate = previousLastReviewDate
            self.previousStability = previousStability
            self.previousDifficulty = previousDifficulty
            self.previousLearningStateRawValue = previousLearningStateRawValue
            self.previousLearningStep = previousLearningStep
            self.previousReviewCount = previousReviewCount
            self.previousLapseCount = previousLapseCount
            self.resultingDueDate = resultingDueDate
            self.resultingLastReviewDate = resultingLastReviewDate
            self.resultingStability = resultingStability
            self.resultingDifficulty = resultingDifficulty
            self.resultingLearningStateRawValue = resultingLearningStateRawValue
            self.resultingLearningStep = resultingLearningStep
            self.resultingReviewCount = resultingReviewCount
            self.resultingLapseCount = resultingLapseCount
        }
    }
}
