import Foundation

struct SystemClock: Clock {
    nonisolated var now: Date {
        Date.now
    }
}
