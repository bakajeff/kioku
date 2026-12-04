import Foundation

actor StudySession {
    private let buildStudyQueue: BuildStudyQueue
    private let reviewCard: ReviewCard
    private let clock: any Clock
    private let deckID: UUID?

    private var readyQueue: [Card] = []
    private var scheduledQueue: [Card] = []
    private var reviewedCardIDs: Set<UUID> = []
    private var totalCount = 0
    /// The actor lets a second `answer` in while the first awaits its save; this turns it away.
    private var isAnswering = false

    init(
        buildStudyQueue: BuildStudyQueue,
        reviewCard: ReviewCard,
        clock: any Clock,
        deckID: UUID? = nil
    ) {
        self.buildStudyQueue = buildStudyQueue
        self.reviewCard = reviewCard
        self.clock = clock
        self.deckID = deckID
    }

    func start() async throws -> StudySessionState {
        readyQueue = try await buildStudyQueue(deckID: deckID)
        scheduledQueue = []
        reviewedCardIDs = []
        totalCount = readyQueue.count

        return state
    }

    func answer(_ rating: ReviewRating) async throws -> StudySessionState {
        guard !isAnswering else {
            throw DomainError.reviewAlreadyInProgress
        }
        isAnswering = true
        defer { isAnswering = false }

        promoteDueCards()
        guard let card = readyQueue.first else {
            throw DomainError.studySessionFinished
        }

        let reviewedCard = try await reviewCard(cardID: card.id, rating: rating)
        readyQueue.removeFirst()
        reviewedCardIDs.insert(card.id)
        scheduleForCurrentSessionIfNeeded(reviewedCard)
        promoteDueCards()

        return state
    }

    func refresh() -> StudySessionState {
        promoteDueCards()
        return state
    }

    var state: StudySessionState {
        return StudySessionState(
            currentCard: readyQueue.first,
            reviewedCount: reviewedCardIDs.count,
            totalCount: totalCount,
            scheduledCardCount: scheduledQueue.count,
            nextReviewDate: scheduledQueue.first?.scheduling.dueDate
        )
    }

    private func scheduleForCurrentSessionIfNeeded(_ card: Card) {
        guard card.scheduling.learningState == .learning || card.scheduling.learningState == .relearning else {
            return
        }

        if card.scheduling.dueDate <= clock.now {
            readyQueue.append(card)
        } else {
            scheduledQueue.append(card)
            scheduledQueue.sort { lhs, rhs in
                if lhs.scheduling.dueDate != rhs.scheduling.dueDate {
                    return lhs.scheduling.dueDate < rhs.scheduling.dueDate
                }
                return lhs.id.uuidString < rhs.id.uuidString
            }
        }
    }

    private func promoteDueCards() {
        let now = clock.now
        let firstFutureIndex = scheduledQueue.firstIndex { $0.scheduling.dueDate > now }
            ?? scheduledQueue.endIndex
        readyQueue.append(contentsOf: scheduledQueue[..<firstFutureIndex])
        scheduledQueue.removeFirst(firstFutureIndex)
    }
}
