import Foundation

extension Sequence where Element == Review {
    nonisolated func sortedByReviewChronology() -> [Review] {
        sorted {
            if $0.reviewedAt == $1.reviewedAt {
                return $0.id.uuidString < $1.id.uuidString
            }

            return $0.reviewedAt < $1.reviewedAt
        }
    }
}
