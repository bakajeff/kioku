import Foundation
import Testing
@testable import Kioku

struct SchedulingStateTests {
    @Test func createsInitialState() {
        let date = Date(timeIntervalSince1970: 1_800)

        let state = SchedulingState.new(dueDate: date)

        #expect(state.dueDate == date)
        #expect(state.lastReviewDate == nil)
        #expect(state.stability == 0)
        #expect(state.difficulty == 0)
        #expect(state.learningState == .new)
        #expect(state.learningStep == nil)
        #expect(state.reviewCount == 0)
        #expect(state.lapseCount == 0)
    }
}
