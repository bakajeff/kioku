import Foundation
import Testing
@testable import Kioku

struct ReviewMapperTests {
    @Test func convertsRecordToDomain() throws {
        let review = try ReviewMapper.toDomain(makeRecord())

        #expect(review.id == UUID(uuidString: "00000000-0000-0000-0000-000000000001")!)
        #expect(review.cardID == UUID(uuidString: "00000000-0000-0000-0000-000000000002")!)
        #expect(review.reviewedAt == Date(timeIntervalSince1970: 7_200))
        #expect(review.rating == .hard)
        #expect(review.previousScheduling == makePreviousScheduling())
        #expect(review.resultingScheduling == makeResultingScheduling())
    }

    @Test func convertsDomainToRecord() {
        let review = makeReview(
            idValue: 3,
            cardID: UUID(uuidString: "00000000-0000-0000-0000-000000000004")!,
            reviewedAt: Date(timeIntervalSince1970: 9_000),
            rating: .easy,
            previousScheduling: makePreviousScheduling(),
            resultingScheduling: makeResultingScheduling()
        )

        let record = ReviewMapper.toRecord(review)

        #expect(record.id == review.id)
        #expect(record.cardID == review.cardID)
        #expect(record.reviewedAt == review.reviewedAt)
        #expect(record.ratingRawValue == review.rating.rawValue)
        expect(record, preservesPreviousScheduling: review.previousScheduling)
        expect(record, preservesResultingScheduling: review.resultingScheduling)
    }

    @Test func updatesRecord() throws {
        let record = makeRecord()
        let updatedReview = makeReview(
            idValue: 1,
            cardID: UUID(uuidString: "00000000-0000-0000-0000-000000000009")!,
            reviewedAt: Date(timeIntervalSince1970: 12_000),
            rating: .again,
            previousScheduling: makeSchedulingState(stability: 8, difficulty: 7, learningState: .review),
            resultingScheduling: makeSchedulingState(stability: 3, difficulty: 6, learningState: .relearning)
        )

        ReviewMapper.update(record, with: updatedReview)

        #expect(try ReviewMapper.toDomain(record) == updatedReview)
    }

    @Test func rejectsInvalidRatingRawValue() {
        let record = makeRecord(ratingRawValue: 999)

        #expect(throws: PersistenceMappingError.invalidReviewRatingRawValue(999)) {
            try ReviewMapper.toDomain(record)
        }
    }

    @Test func rejectsInvalidPreviousLearningStateRawValue() {
        let record = makeRecord(previousLearningStateRawValue: 998)

        #expect(throws: PersistenceMappingError.invalidLearningStateRawValue(998)) {
            try ReviewMapper.toDomain(record)
        }
    }

    @Test func rejectsInvalidResultingLearningStateRawValue() {
        let record = makeRecord(resultingLearningStateRawValue: 997)

        #expect(throws: PersistenceMappingError.invalidLearningStateRawValue(997)) {
            try ReviewMapper.toDomain(record)
        }
    }

    private func makeRecord(
        ratingRawValue: Int = ReviewRating.hard.rawValue,
        previousLearningStateRawValue: Int = LearningState.learning.rawValue,
        resultingLearningStateRawValue: Int = LearningState.review.rawValue
    ) -> ReviewRecord {
        ReviewRecord(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!,
            cardID: UUID(uuidString: "00000000-0000-0000-0000-000000000002")!,
            reviewedAt: Date(timeIntervalSince1970: 7_200),
            ratingRawValue: ratingRawValue,
            previousDueDate: Date(timeIntervalSince1970: 5_400),
            previousLastReviewDate: Date(timeIntervalSince1970: 3_600),
            previousStability: 2.5,
            previousDifficulty: 3.5,
            previousLearningStateRawValue: previousLearningStateRawValue,
            previousLearningStep: 1,
            previousReviewCount: 7,
            previousLapseCount: 2,
            resultingDueDate: Date(timeIntervalSince1970: 86_400),
            resultingLastReviewDate: Date(timeIntervalSince1970: 7_200),
            resultingStability: 4.5,
            resultingDifficulty: 5.5,
            resultingLearningStateRawValue: resultingLearningStateRawValue,
            resultingLearningStep: nil,
            resultingReviewCount: 8,
            resultingLapseCount: 3
        )
    }

    private func makePreviousScheduling() -> SchedulingState {
        makeSchedulingState(
            dueDate: Date(timeIntervalSince1970: 5_400),
            lastReviewDate: Date(timeIntervalSince1970: 3_600),
            stability: 2.5,
            difficulty: 3.5,
            learningState: .learning,
            learningStep: 1,
            reviewCount: 7,
            lapseCount: 2
        )
    }

    private func makeResultingScheduling() -> SchedulingState {
        makeSchedulingState(
            dueDate: Date(timeIntervalSince1970: 86_400),
            lastReviewDate: Date(timeIntervalSince1970: 7_200),
            stability: 4.5,
            difficulty: 5.5,
            learningState: .review,
            learningStep: nil,
            reviewCount: 8,
            lapseCount: 3
        )
    }

    private func expect(_ record: ReviewRecord, preservesPreviousScheduling scheduling: SchedulingState) {
        #expect(record.previousDueDate == scheduling.dueDate)
        #expect(record.previousLastReviewDate == scheduling.lastReviewDate)
        #expect(record.previousStability == scheduling.stability)
        #expect(record.previousDifficulty == scheduling.difficulty)
        #expect(record.previousLearningStateRawValue == scheduling.learningState.rawValue)
        #expect(record.previousLearningStep == scheduling.learningStep)
        #expect(record.previousReviewCount == scheduling.reviewCount)
        #expect(record.previousLapseCount == scheduling.lapseCount)
    }

    private func expect(_ record: ReviewRecord, preservesResultingScheduling scheduling: SchedulingState) {
        #expect(record.resultingDueDate == scheduling.dueDate)
        #expect(record.resultingLastReviewDate == scheduling.lastReviewDate)
        #expect(record.resultingStability == scheduling.stability)
        #expect(record.resultingDifficulty == scheduling.difficulty)
        #expect(record.resultingLearningStateRawValue == scheduling.learningState.rawValue)
        #expect(record.resultingLearningStep == scheduling.learningStep)
        #expect(record.resultingReviewCount == scheduling.reviewCount)
        #expect(record.resultingLapseCount == scheduling.lapseCount)
    }
}
