nonisolated enum DomainError: Error, Equatable {
    case emptyDeckName
    case emptyCardFront
    case cardNotFound
    case deckNotFound
    case schedulingFailed
    case studySessionFinished
    case reviewAlreadyInProgress
}
