struct StudySessionState: Equatable, Sendable {
    let currentCard: Card?
    let reviewedCount: Int
    let totalCount: Int

    var isFinished: Bool {
        currentCard == nil
    }
}
