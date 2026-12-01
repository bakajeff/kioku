import Foundation

nonisolated struct SchedulingState: Equatable, Sendable {
    var dueDate: Date
    var lastReviewDate: Date?
    var stability: Double
    var difficulty: Double
    var learningState: LearningState
    var learningStep: Int?
    var reviewCount: Int
    var lapseCount: Int

    init(
        dueDate: Date,
        lastReviewDate: Date?,
        stability: Double,
        difficulty: Double,
        learningState: LearningState,
        learningStep: Int?,
        reviewCount: Int = 0,
        lapseCount: Int = 0
    ) {
        self.dueDate = dueDate
        self.lastReviewDate = lastReviewDate
        self.stability = stability
        self.difficulty = difficulty
        self.learningState = learningState
        self.learningStep = learningStep
        self.reviewCount = reviewCount
        self.lapseCount = lapseCount
    }

    static func new(dueDate: Date) -> SchedulingState {
        SchedulingState(
            dueDate: dueDate,
            lastReviewDate: nil,
            stability: 0,
            difficulty: 0,
            learningState: .new,
            learningStep: nil,
            reviewCount: 0,
            lapseCount: 0
        )
    }
}
