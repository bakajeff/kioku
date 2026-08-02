import Foundation
import Observation

@MainActor
@Observable
final class StudyViewModel {
    private let session: StudySession
    private let speechSynthesizer: any SpeechSynthesizer

    private(set) var currentCard: Card?
    private(set) var reviewedCount = 0
    private(set) var totalCount = 0
    private(set) var isAnswerRevealed = false
    private(set) var isLoading = false
    private(set) var isReviewing = false
    var errorMessage: LocalizedStringResource?

    init(session: StudySession, speechSynthesizer: any SpeechSynthesizer) {
        self.session = session
        self.speechSynthesizer = speechSynthesizer
    }

    var isFinished: Bool {
        currentCard == nil && totalCount > 0
    }

    var isEmpty: Bool {
        currentCard == nil && totalCount == 0 && !isLoading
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
            errorMessage = "Unable to start study session."
        }
    }

    func revealAnswer() {
        guard currentCard != nil else {
            return
        }

        isAnswerRevealed = true
    }

    func speakCurrentCardFront() {
        guard let currentCard else {
            return
        }

        do {
            try speechSynthesizer.speak(currentCard.front)
        } catch {
            speechSynthesizer.stop()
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
            errorMessage = "Unable to save your review."
        }
    }

    func stopSpeaking() {
        speechSynthesizer.stop()
    }

    private func apply(_ state: StudySessionState) {
        let previousCardID = currentCard?.id
        currentCard = state.currentCard
        reviewedCount = state.reviewedCount
        totalCount = state.totalCount

        if previousCardID != currentCard?.id {
            speechSynthesizer.stop()
        }
    }
}

#if DEBUG
extension StudyViewModel {
    static func preview(
        currentCard: Card? = nil,
        reviewedCount: Int = 0,
        totalCount: Int = 1,
        isAnswerRevealed: Bool = false,
        isLoading: Bool = false,
        isReviewing: Bool = false,
        errorMessage: LocalizedStringResource? = nil
    ) -> StudyViewModel {
        let viewModel = PreviewUseCaseFactory().makeStudyViewModel(deckID: currentCard?.deckID)
        viewModel.currentCard = currentCard
        viewModel.reviewedCount = reviewedCount
        viewModel.totalCount = totalCount
        viewModel.isAnswerRevealed = isAnswerRevealed
        viewModel.isLoading = isLoading
        viewModel.isReviewing = isReviewing
        viewModel.errorMessage = errorMessage
        return viewModel
    }
}
#endif
