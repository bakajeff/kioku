#if DEBUG
import Foundation

nonisolated struct FixedClock: Clock {
    let now: Date
}
#endif
