import Foundation
import Testing
@testable import Kioku

@MainActor
struct StudyViewModelTests {
    @Test func startsSessionWithCurrentCard() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let card = makeDueCard(idValue: 1, deckID: UUID(), now: now)
        let dependencies = makeDependencies(cards: [card], now: now)

        await dependencies.viewModel.start()

        #expect(dependencies.viewModel.currentCard == card)
        #expect(dependencies.viewModel.reviewedCount == 0)
        #expect(dependencies.viewModel.totalCount == 1)
        #expect(!dependencies.viewModel.isAnswerRevealed)
        #expect(!dependencies.viewModel.isEmpty)
        #expect(!dependencies.viewModel.isFinished)
    }

    @Test func startsEmptySession() async throws {
        let dependencies = makeDependencies(cards: [])

        await dependencies.viewModel.start()

        #expect(dependencies.viewModel.currentCard == nil)
        #expect(dependencies.viewModel.reviewedCount == 0)
        #expect(dependencies.viewModel.totalCount == 0)
        #expect(dependencies.viewModel.isEmpty)
        #expect(!dependencies.viewModel.isFinished)
    }

    @Test func revealsAnswer() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let card = makeDueCard(idValue: 1, deckID: UUID(), now: now)
        let dependencies = makeDependencies(cards: [card], now: now)
        await dependencies.viewModel.start()

        dependencies.viewModel.revealAnswer()

        #expect(dependencies.viewModel.isAnswerRevealed)
    }

    @Test func exposesPredictedIntervalsForEveryRating() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let card = makeDueCard(idValue: 1, deckID: UUID(), now: now)
        let dependencies = makeDependencies(cards: [card], now: now)

        await dependencies.viewModel.start()

        #expect(dependencies.viewModel.ratingIntervals == [
            .again: 10_000,
            .hard: 10_000,
            .good: 10_000,
            .easy: 10_000
        ])
    }

    @Test func representsWaitingStateAfterShortTermReview() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let nextReviewDate = now.addingTimeInterval(300)
        let card = makeDueCard(idValue: 1, deckID: UUID(), now: now)
        let dependencies = makeDependencies(
            cards: [card],
            now: now,
            schedulingEngine: ShortTermStudyViewSchedulingEngine(nextReviewDate: nextReviewDate)
        )
        await dependencies.viewModel.start()
        dependencies.viewModel.revealAnswer()

        await dependencies.viewModel.answer(.again)

        #expect(dependencies.viewModel.currentCard == nil)
        #expect(dependencies.viewModel.reviewedCount == 1)
        #expect(dependencies.viewModel.scheduledCardCount == 1)
        #expect(dependencies.viewModel.nextReviewDate == nextReviewDate)
        #expect(dependencies.viewModel.isWaiting)
        #expect(!dependencies.viewModel.isFinished)
        #expect(dependencies.viewModel.ratingIntervals.isEmpty)
    }

    @Test func resumesImmediatelyWhenScheduledCardIsAlreadyDue() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let nextReviewDate = now.addingTimeInterval(300)
        let clock = MutableStudyViewClock(now: now)
        let card = makeDueCard(idValue: 1, deckID: UUID(), now: now)
        let dependencies = makeDependencies(
            cards: [card],
            schedulingEngine: ShortTermStudyViewSchedulingEngine(nextReviewDate: nextReviewDate),
            clock: clock
        )
        await dependencies.viewModel.start()
        dependencies.viewModel.revealAnswer()
        await dependencies.viewModel.answer(.again)

        clock.advance(to: nextReviewDate)
        await dependencies.viewModel.resumeWhenNextCardIsDue()

        #expect(dependencies.viewModel.currentCard?.id == card.id)
        #expect(dependencies.viewModel.scheduledCardCount == 0)
        #expect(dependencies.viewModel.nextReviewDate == nil)
        #expect(!dependencies.viewModel.isWaiting)
    }

    @Test func answersAndAdvancesToNextCard() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let firstCard = makeDueCard(idValue: 1, deckID: UUID(), now: now)
        let secondCard = makeDueCard(idValue: 2, deckID: UUID(), now: now)
        let dependencies = makeDependencies(cards: [firstCard, secondCard], now: now)
        await dependencies.viewModel.start()
        dependencies.viewModel.revealAnswer()

        await dependencies.viewModel.answer(.good)

        #expect(dependencies.viewModel.currentCard == secondCard)
        #expect(dependencies.viewModel.reviewedCount == 1)
        #expect(dependencies.viewModel.totalCount == 2)
        #expect(!dependencies.viewModel.isAnswerRevealed)
        #expect(dependencies.viewModel.errorMessage == nil)
    }

    @Test func finishesAfterLastAnswer() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let card = makeDueCard(idValue: 1, deckID: UUID(), now: now)
        let dependencies = makeDependencies(cards: [card], now: now)
        await dependencies.viewModel.start()
        dependencies.viewModel.revealAnswer()

        await dependencies.viewModel.answer(.easy)

        #expect(dependencies.viewModel.currentCard == nil)
        #expect(dependencies.viewModel.reviewedCount == 1)
        #expect(dependencies.viewModel.totalCount == 1)
        #expect(dependencies.viewModel.isFinished)
    }

    @Test func doesNotAnswerBeforeReveal() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let card = makeDueCard(idValue: 1, deckID: UUID(), now: now)
        let reviewHistoryRepository = CountingReviewHistoryRepository()
        let dependencies = makeDependencies(
            cards: [card],
            now: now,
            reviewHistoryRepository: reviewHistoryRepository
        )
        await dependencies.viewModel.start()

        await dependencies.viewModel.answer(.good)

        #expect(dependencies.viewModel.currentCard == card)
        #expect(dependencies.viewModel.reviewedCount == 0)
        #expect(await reviewHistoryRepository.saveCallCount == 0)
    }

    @Test func blocksDuplicateAnswerWhileReviewing() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let card = makeDueCard(idValue: 1, deckID: UUID(), now: now)
        let reviewHistoryRepository = BlockingReviewHistoryRepository()
        let dependencies = makeDependencies(
            cards: [card],
            now: now,
            reviewHistoryRepository: reviewHistoryRepository
        )
        await dependencies.viewModel.start()
        dependencies.viewModel.revealAnswer()

        let answerTask = Task {
            await dependencies.viewModel.answer(.good)
        }
        await reviewHistoryRepository.waitUntilSaveStarts()

        #expect(dependencies.viewModel.isReviewing)
        await dependencies.viewModel.answer(.easy)
        #expect(await reviewHistoryRepository.saveCallCount == 1)

        await reviewHistoryRepository.finishSave()
        await answerTask.value
    }

    @Test func keepsCurrentCardVisibleWhenReviewFails() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let card = makeDueCard(idValue: 1, deckID: UUID(), now: now)
        let dependencies = makeDependencies(
            cards: [card],
            now: now,
            schedulingEngine: FailingStudyViewSchedulingEngine()
        )
        await dependencies.viewModel.start()
        dependencies.viewModel.revealAnswer()

        await dependencies.viewModel.answer(.again)

        #expect(dependencies.viewModel.currentCard == card)
        #expect(dependencies.viewModel.reviewedCount == 0)
        #expect(dependencies.viewModel.isAnswerRevealed)
        #expect(dependencies.viewModel.errorMessage == "Unable to save your review.")
        #expect(!dependencies.viewModel.isReviewing)
    }

    @Test func requestsFrontSpeechForCurrentCard() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let card = makeDueCard(idValue: 1, deckID: UUID(), now: now)
        let speechSynthesizer = SpySpeechSynthesizer()
        let dependencies = makeDependencies(
            cards: [card],
            now: now,
            speechSynthesizer: speechSynthesizer
        )
        await dependencies.viewModel.start()

        await dependencies.viewModel.speakCurrentCardFront()

        #expect(speechSynthesizer.spokenTexts == [card.front])
        #expect(speechSynthesizer.spokenLanguages == [.portugueseBrazil])
    }

    @Test func allowsRepeatingFrontSpeech() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let card = makeDueCard(idValue: 1, deckID: UUID(), now: now)
        let speechSynthesizer = SpySpeechSynthesizer()
        let dependencies = makeDependencies(
            cards: [card],
            now: now,
            speechSynthesizer: speechSynthesizer
        )
        await dependencies.viewModel.start()

        await dependencies.viewModel.speakCurrentCardFront()
        await dependencies.viewModel.speakCurrentCardFront()

        #expect(speechSynthesizer.spokenTexts == [card.front, card.front])
    }

    @Test func doesNotRequestSpeechWithoutCurrentCard() async throws {
        let speechSynthesizer = SpySpeechSynthesizer()
        let dependencies = makeDependencies(cards: [], speechSynthesizer: speechSynthesizer)
        await dependencies.viewModel.start()

        await dependencies.viewModel.speakCurrentCardFront()

        #expect(speechSynthesizer.spokenTexts.isEmpty)
    }

    @Test func stopsSpeechWhenAdvancingToNextCard() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let firstCard = makeDueCard(idValue: 1, deckID: UUID(), now: now)
        let secondCard = makeDueCard(idValue: 2, deckID: UUID(), now: now)
        let speechSynthesizer = SpySpeechSynthesizer()
        let dependencies = makeDependencies(
            cards: [firstCard, secondCard],
            now: now,
            speechSynthesizer: speechSynthesizer
        )
        await dependencies.viewModel.start()
        speechSynthesizer.reset()
        dependencies.viewModel.revealAnswer()

        await dependencies.viewModel.answer(.good)

        #expect(dependencies.viewModel.currentCard == secondCard)
        #expect(speechSynthesizer.stopCallCount == 1)
    }

    @Test func stopsSpeechWhenSessionFinishes() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let card = makeDueCard(idValue: 1, deckID: UUID(), now: now)
        let speechSynthesizer = SpySpeechSynthesizer()
        let dependencies = makeDependencies(
            cards: [card],
            now: now,
            speechSynthesizer: speechSynthesizer
        )
        await dependencies.viewModel.start()
        speechSynthesizer.reset()
        dependencies.viewModel.revealAnswer()

        await dependencies.viewModel.answer(.easy)

        #expect(dependencies.viewModel.isFinished)
        #expect(speechSynthesizer.stopCallCount == 1)
    }

    @Test func stopSpeakingStopsSpeech() async throws {
        let speechSynthesizer = SpySpeechSynthesizer()
        let dependencies = makeDependencies(cards: [], speechSynthesizer: speechSynthesizer)

        dependencies.viewModel.stopSpeaking()

        #expect(speechSynthesizer.stopCallCount == 1)
    }

    @Test func speechFailureDoesNotChangeStudyFlow() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let card = makeDueCard(idValue: 1, deckID: UUID(), now: now)
        let speechSynthesizer = FailingSpeechSynthesizer()
        let dependencies = makeDependencies(
            cards: [card],
            now: now,
            speechSynthesizer: speechSynthesizer
        )
        await dependencies.viewModel.start()

        await dependencies.viewModel.speakCurrentCardFront()

        #expect(dependencies.viewModel.currentCard == card)
        #expect(dependencies.viewModel.reviewedCount == 0)
        #expect(dependencies.viewModel.errorMessage == nil)
        #expect(speechSynthesizer.stopCallCount == 2)
    }

    @Test func usesCurrentCardsDeckSpeechLanguage() async throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let card = makeDueCard(idValue: 1, deckID: UUID(), now: now)
        let deck = makeDeck(for: card.deckID, speechLanguage: .japaneseJapan)
        let speechSynthesizer = SpySpeechSynthesizer()
        let dependencies = makeDependencies(
            cards: [card],
            decks: [deck],
            now: now,
            speechSynthesizer: speechSynthesizer
        )
        await dependencies.viewModel.start()

        await dependencies.viewModel.speakCurrentCardFront()

        #expect(speechSynthesizer.spokenTexts == [card.front])
        #expect(speechSynthesizer.spokenLanguages == [.japaneseJapan])
    }

    private func makeDependencies(
        cards: [Card],
        decks: [Deck]? = nil,
        now: Date = Date(timeIntervalSince1970: 10_000),
        schedulingEngine: any SchedulingEngine = StudyViewSchedulingEngine(),
        reviewHistoryRepository: any ReviewHistoryRepository = CountingReviewHistoryRepository(),
        speechSynthesizer: (any SpeechSynthesizer)? = nil,
        clock: (any Clock)? = nil
    ) -> StudyViewModelDependencies {
        let speechSynthesizer = speechSynthesizer ?? SpySpeechSynthesizer()
        let clock = clock ?? FixedClock(now: now)
        let cardRepository = InMemoryCardRepository(cards: cards)
        let decks = decks ?? cards.map { makeDeck(for: $0.deckID) }
        let deckRepository = InMemoryDeckRepository(decks: decks)
        let buildStudyQueue = BuildStudyQueue(
            deckRepository: deckRepository,
            cardRepository: cardRepository,
            clock: clock
        )
        let reviewCard = ReviewCard(
            cardRepository: cardRepository,
            reviewTransaction: InMemoryReviewTransaction(
                cardRepository: cardRepository,
                reviewHistoryRepository: reviewHistoryRepository
            ),
            schedulingEngine: schedulingEngine,
            clock: clock,
            uuidGenerator: FixedUUIDGenerator(uuid: UUID(uuidString: "00000000-0000-0000-0000-000000000999")!)
        )
        let session = StudySession(
            buildStudyQueue: buildStudyQueue,
            reviewCard: reviewCard,
            clock: clock
        )

        return StudyViewModelDependencies(
            viewModel: StudyViewModel(
                session: session,
                previewReviewRatings: PreviewReviewRatings(
                    schedulingEngine: schedulingEngine,
                    clock: clock
                ),
                clock: clock,
                speakCardFront: SpeakCardFront(
                    deckRepository: deckRepository,
                    speechSynthesizer: speechSynthesizer
                )
            )
        )
    }

    private func makeDeck(
        for id: UUID,
        speechLanguage: SpeechLanguage = .defaultLanguage
    ) -> Deck {
        Deck(
            id: id,
            name: "Deck",
            speechLanguage: speechLanguage,
            createdAt: Date(timeIntervalSince1970: 1_800),
            updatedAt: Date(timeIntervalSince1970: 1_800),
            isArchived: false
        )
    }

    private func makeDueCard(idValue: Int, deckID: UUID, now: Date) -> Card {
        makeCard(
            idValue: idValue,
            deckID: deckID,
            front: String(idValue),
            scheduling: makeSchedulingState(dueDate: now, learningState: .review)
        )
    }
}

private struct StudyViewModelDependencies {
    let viewModel: StudyViewModel
}

private actor CountingReviewHistoryRepository: ReviewHistoryRepository {
    private var storage: [UUID: Review] = [:]
    private(set) var saveCallCount = 0

    func save(_ review: Review) {
        saveCallCount += 1
        storage[review.id] = review
    }

    func review(id: UUID) -> Review? {
        storage[id]
    }

    func reviews(cardID: UUID) -> [Review] {
        storage.values
            .filter { $0.cardID == cardID }
            .sortedByReviewChronology()
    }
}

private actor BlockingReviewHistoryRepository: ReviewHistoryRepository {
    private var storage: [UUID: Review] = [:]
    private(set) var saveCallCount = 0
    private var didStartSave = false
    private var startContinuations: [CheckedContinuation<Void, Never>] = []
    private var finishContinuation: CheckedContinuation<Void, Never>?

    func save(_ review: Review) async {
        saveCallCount += 1
        didStartSave = true
        startContinuations.forEach { $0.resume() }
        startContinuations.removeAll()

        await withCheckedContinuation { continuation in
            finishContinuation = continuation
        }
        storage[review.id] = review
    }

    func review(id: UUID) -> Review? {
        storage[id]
    }

    func reviews(cardID: UUID) -> [Review] {
        storage.values
            .filter { $0.cardID == cardID }
            .sortedByReviewChronology()
    }

    func waitUntilSaveStarts() async {
        if didStartSave {
            return
        }

        await withCheckedContinuation { continuation in
            startContinuations.append(continuation)
        }
    }

    func finishSave() {
        finishContinuation?.resume()
        finishContinuation = nil
    }
}

private nonisolated struct StudyViewSchedulingEngine: SchedulingEngine {
    func schedule(
        state: SchedulingState,
        rating: ReviewRating,
        reviewedAt: Date
    ) -> SchedulingResult {
        SchedulingResult(
            state: makeSchedulingState(
                dueDate: Date(timeIntervalSince1970: 20_000),
                lastReviewDate: reviewedAt,
                learningState: .review
            )
        )
    }
}

private nonisolated struct FailingStudyViewSchedulingEngine: SchedulingEngine {
    func schedule(
        state: SchedulingState,
        rating: ReviewRating,
        reviewedAt: Date
    ) throws -> SchedulingResult {
        throw StudyViewSchedulingFailure.failed
    }
}

private nonisolated struct ShortTermStudyViewSchedulingEngine: SchedulingEngine {
    let nextReviewDate: Date

    func schedule(
        state: SchedulingState,
        rating: ReviewRating,
        reviewedAt: Date
    ) -> SchedulingResult {
        SchedulingResult(
            state: makeSchedulingState(
                dueDate: nextReviewDate,
                lastReviewDate: reviewedAt,
                learningState: rating == .again ? .relearning : .learning,
                learningStep: 0
            )
        )
    }
}

private enum StudyViewSchedulingFailure: Error {
    case failed
}

private final nonisolated class MutableStudyViewClock: Clock, @unchecked Sendable {
    private let lock = NSLock()
    private var storedNow: Date

    init(now: Date) {
        storedNow = now
    }

    nonisolated var now: Date {
        lock.withLock { storedNow }
    }

    nonisolated func advance(to date: Date) {
        lock.withLock {
            storedNow = date
        }
    }
}

@MainActor
private final class SpySpeechSynthesizer: SpeechSynthesizer {
    private(set) var spokenTexts: [String] = []
    private(set) var spokenLanguages: [SpeechLanguage] = []
    private(set) var stopCallCount = 0

    func speak(_ text: String, language: SpeechLanguage) {
        spokenTexts.append(text)
        spokenLanguages.append(language)
    }

    func stop() {
        stopCallCount += 1
    }

    func reset() {
        spokenTexts.removeAll()
        spokenLanguages.removeAll()
        stopCallCount = 0
    }
}

@MainActor
private final class FailingSpeechSynthesizer: SpeechSynthesizer {
    private(set) var stopCallCount = 0

    func speak(_ text: String, language: SpeechLanguage) throws {
        throw SpeechFailure.failed
    }

    func stop() {
        stopCallCount += 1
    }
}

private enum SpeechFailure: Error {
    case failed
}
