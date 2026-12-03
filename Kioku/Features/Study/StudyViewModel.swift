import Foundation
import OSLog
import Observation

@MainActor
@Observable
final class StudyViewModel {
    private let session: StudySession
    private let previewReviewRatings: PreviewReviewRatings
    private let clock: any Clock
    private let speakCardFront: SpeakCardFront

    private(set) var currentCard: Card?
    private(set) var reviewedCount = 0
    private(set) var totalCount = 0
    private(set) var scheduledCardCount = 0
    private(set) var nextReviewDate: Date?
    private(set) var ratingIntervals: [ReviewRating: TimeInterval] = [:]
    private(set) var isAnswerRevealed = false
    private(set) var isLoading = false
    private(set) var isReviewing = false
    var errorMessage: LocalizedStringResource?

    init(
        session: StudySession,
        previewReviewRatings: PreviewReviewRatings,
        clock: any Clock,
        speakCardFront: SpeakCardFront
    ) {
        self.session = session
        self.previewReviewRatings = previewReviewRatings
        self.clock = clock
        self.speakCardFront = speakCardFront
    }

    var isFinished: Bool {
        currentCard == nil && totalCount > 0 && scheduledCardCount == 0
    }

    var isEmpty: Bool {
        currentCard == nil && totalCount == 0 && !isLoading
    }

    var isWaiting: Bool {
        currentCard == nil && scheduledCardCount > 0
    }

    func start() async {
        isLoading = true
        defer { isLoading = false }

        do {
            apply(try await session.start())
            isAnswerRevealed = false
            errorMessage = nil
        } catch DomainError.deckNotFound {
            errorMessage = "Deck not found."
        } catch {
            Logger.study.error("Start study session failed: \(error.logSummary, privacy: .public) \(error, privacy: .private)")
            errorMessage = "Unable to start study session."
        }
    }

    func revealAnswer() {
        guard currentCard != nil else {
            return
        }

        isAnswerRevealed = true
    }

    func speakCurrentCardFront() async {
        guard let currentCard else {
            return
        }

        do {
            try await speakCardFront(card: currentCard)
        } catch {
            // Speech is optional, so the session goes on silently; the log keeps the reason.
            Logger.speech.error("Read card front failed: \(error.logSummary, privacy: .public) \(error, privacy: .private)")
            speakCardFront.stop()
        }
    }

    func answer(_ rating: ReviewRating) async {
        guard !isReviewing, isAnswerRevealed, currentCard != nil else {
            return
        }

        isReviewing = true
        defer { isReviewing = false }

        do {
            apply(try await session.answer(rating))
            isAnswerRevealed = false
            errorMessage = nil
        } catch DomainError.studySessionFinished {
            errorMessage = "The study session has already ended."
        } catch {
            Logger.study.error("Save review failed: \(error.logSummary, privacy: .public) \(error, privacy: .private)")
            errorMessage = "Unable to save your review."
        }
    }

    func stopSpeaking() {
        speakCardFront.stop()
    }

    func resumeWhenNextCardIsDue() async {
        guard let nextReviewDate else {
            return
        }

        let delay = max(nextReviewDate.timeIntervalSince(clock.now), 0)
        do {
            try await Task.sleep(for: .seconds(delay), tolerance: .zero)
        } catch {
            return
        }

        guard !Task.isCancelled else {
            return
        }

        apply(await session.refresh())
    }

    private func apply(_ state: StudySessionState) {
        let previousCard = currentCard
        currentCard = state.currentCard
        reviewedCount = state.reviewedCount
        totalCount = state.totalCount
        scheduledCardCount = state.scheduledCardCount
        nextReviewDate = state.nextReviewDate
        ratingIntervals = currentCard.map(previewIntervals(for:)) ?? [:]

        if previousCard != currentCard {
            speakCardFront.stop()
        }
    }

    /// The buttons still work without intervals, so a failure only hides them and is logged.
    private func previewIntervals(for card: Card) -> [ReviewRating: TimeInterval] {
        do {
            return try previewReviewRatings(card: card)
        } catch {
            Logger.scheduling.error("Preview rating intervals failed: \(error.logSummary, privacy: .public) \(error, privacy: .private)")
            return [:]
        }
    }
}

#if DEBUG
extension StudyViewModel {
    static func preview(
        currentCard: Card? = nil,
        reviewedCount: Int = 0,
        totalCount: Int = 1,
        scheduledCardCount: Int = 0,
        nextReviewDate: Date? = nil,
        ratingIntervals: [ReviewRating: TimeInterval]? = nil,
        isAnswerRevealed: Bool = false,
        isLoading: Bool = false,
        isReviewing: Bool = false,
        errorMessage: LocalizedStringResource? = nil
    ) -> StudyViewModel {
        let viewModel = PreviewUseCaseFactory().makeStudyViewModel(deckID: currentCard?.deckID)
        viewModel.currentCard = currentCard
        viewModel.reviewedCount = reviewedCount
        viewModel.totalCount = totalCount
        viewModel.scheduledCardCount = scheduledCardCount
        viewModel.nextReviewDate = nextReviewDate
        viewModel.ratingIntervals = ratingIntervals ?? currentCard.map { _ in
            [.again: 60, .hard: 300, .good: 86_400, .easy: 345_600]
        } ?? [:]
        viewModel.isAnswerRevealed = isAnswerRevealed
        viewModel.isLoading = isLoading
        viewModel.isReviewing = isReviewing
        viewModel.errorMessage = errorMessage
        return viewModel
    }
}
#endif
