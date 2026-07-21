import Foundation

actor StudySession {
    private let buildStudyQueue: BuildStudyQueue
    private let reviewCard: ReviewCard
    private let deckID: UUID?

    private var queue: [Card] = []
    private var currentIndex = 0

    init(
        buildStudyQueue: BuildStudyQueue,
        reviewCard: ReviewCard,
        deckID: UUID? = nil
    ) {
        self.buildStudyQueue = buildStudyQueue
        self.reviewCard = reviewCard
        self.deckID = deckID
    }

    func start() async throws -> StudySessionState {
        queue = try await buildStudyQueue(deckID: deckID)
        currentIndex = 0

        return state
    }

    func answer(_ rating: ReviewRating) async throws -> StudySessionState {
        guard let card = state.currentCard else {
            throw DomainError.studySessionFinished
        }

        _ = try await reviewCard(cardID: card.id, rating: rating)
        currentIndex += 1

        return state
    }

    var state: StudySessionState {
        let currentCard = currentIndex < queue.count ? queue[currentIndex] : nil

        return StudySessionState(
            currentCard: currentCard,
            reviewedCount: min(currentIndex, queue.count),
            totalCount: queue.count
        )
    }
}
