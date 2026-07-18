import Foundation

struct SchedulingState: Equatable, Sendable {
    var dueDate: Date
    var lastReviewDate: Date?
    var stability: Double
    var difficulty: Double
    var learningState: LearningState
    var learningStep: Int?

    static func new(dueDate: Date) -> SchedulingState {
        SchedulingState(
            dueDate: dueDate,
            lastReviewDate: nil,
            stability: 0,
            difficulty: 0,
            learningState: .new,
            learningStep: nil
        )
    }
}
