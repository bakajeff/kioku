nonisolated enum PersistenceMappingError: Error, Equatable {
    case invalidLearningStateRawValue(Int)
    case invalidReviewRatingRawValue(Int)
}
