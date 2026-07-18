import Foundation
import Testing
@testable import Kioku

struct FSRSSchedulingEngineTests {
    @Test func schedulesAllRatings() throws {
        let engine = FSRSSchedulingEngine(configuration: try SchedulerConfiguration())
        let reviewedAt = Date(timeIntervalSince1970: 1_800)
        let state = SchedulingState.new(dueDate: reviewedAt)

        for rating in ReviewRating.allCases {
            let result = try engine.schedule(state: state, rating: rating, reviewedAt: reviewedAt)

            #expect(result.state.lastReviewDate == reviewedAt)
            #expect(result.state.stability > 0)
            #expect(result.state.difficulty > 0)
        }
    }

    @Test func usesReviewedAtParameter() throws {
        let engine = FSRSSchedulingEngine(configuration: try SchedulerConfiguration())
        let dueDate = Date(timeIntervalSince1970: 1_800)
        let reviewedAt = Date(timeIntervalSince1970: 3_600)
        let state = SchedulingState.new(dueDate: dueDate)

        let result = try engine.schedule(state: state, rating: .good, reviewedAt: reviewedAt)

        #expect(result.state.lastReviewDate == reviewedAt)
    }

    @Test func appliesConfiguration() throws {
        let reviewedAt = Date(timeIntervalSince1970: 1_800)
        let state = SchedulingState.new(dueDate: reviewedAt)
        let shortIntervalEngine = FSRSSchedulingEngine(
            configuration: try SchedulerConfiguration(desiredRetention: 0.90, maximumInterval: 1)
        )

        let result = try shortIntervalEngine.schedule(state: state, rating: .easy, reviewedAt: reviewedAt)

        #expect(result.state.dueDate <= reviewedAt.addingTimeInterval(86_400))
    }

    @Test func conformsToSchedulingEngineContract() throws {
        let engine: any SchedulingEngine = FSRSSchedulingEngine(configuration: try SchedulerConfiguration())
        let reviewedAt = Date(timeIntervalSince1970: 1_800)

        let result = try engine.schedule(
            state: .new(dueDate: reviewedAt),
            rating: .good,
            reviewedAt: reviewedAt
        )

        #expect(result.state.learningState == .learning || result.state.learningState == .review)
    }
}
