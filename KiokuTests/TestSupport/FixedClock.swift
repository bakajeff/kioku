import Foundation
@testable import Kioku

nonisolated struct FixedClock: Clock {
    let now: Date
}
