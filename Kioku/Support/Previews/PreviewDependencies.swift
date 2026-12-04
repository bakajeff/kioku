#if DEBUG
import Foundation

nonisolated struct PreviewSchedulingEngine: SchedulingEngine {
    func schedule(
        state: SchedulingState,
        rating: ReviewRating,
        reviewedAt: Date
    ) -> SchedulingState {
        let interval: TimeInterval = switch rating {
        case .again: 300
        case .hard: 86_400
        case .good: 86_400 * 3
        case .easy: 86_400 * 7
        }

        return SchedulingState(
            dueDate: reviewedAt.addingTimeInterval(interval),
            lastReviewDate: reviewedAt,
            stability: max(state.stability, 1),
            difficulty: max(state.difficulty, 1),
            learningState: rating == .again ? .relearning : .review,
            learningStep: rating == .again ? 0 : nil
        )
    }
}

@MainActor
final class PreviewSpeechSynthesizer: SpeechSynthesizer {
    private(set) var spokenText: String?

    func speak(_ text: String, language: SpeechLanguage) {
        spokenText = text
    }

    func stop() {
        spokenText = nil
    }
}

@MainActor
final class PreviewVoiceCatalog: VoiceCatalog {
    var languagesWithNaturalVoice: Set<SpeechLanguage>

    init(languagesWithNaturalVoice: Set<SpeechLanguage> = Set(SpeechLanguage.allCases)) {
        self.languagesWithNaturalVoice = languagesWithNaturalVoice
    }

    func hasNaturalVoice(for language: SpeechLanguage) -> Bool {
        languagesWithNaturalVoice.contains(language)
    }
}

extension AppDependencies {
    /// In-memory adapters holding the preview fixtures, with a fixed clock.
    static func preview(
        decks: [Deck] = PreviewFixtures.decks,
        cards: [Card] = PreviewFixtures.cards,
        reviews: [Review] = PreviewFixtures.reviews,
        now: Date = PreviewFixtures.now
    ) -> AppDependencies {
        let cardRepository = InMemoryCardRepository(cards: cards)
        let reviewHistoryRepository = InMemoryReviewHistoryRepository(reviews: reviews)

        return AppDependencies(
            deckRepository: InMemoryDeckRepository(decks: decks),
            cardRepository: cardRepository,
            reviewHistoryRepository: reviewHistoryRepository,
            reviewTransaction: InMemoryReviewTransaction(
                cardRepository: cardRepository,
                reviewHistoryRepository: reviewHistoryRepository
            ),
            schedulingEngine: PreviewSchedulingEngine(),
            speechSynthesizer: PreviewSpeechSynthesizer(),
            voiceCatalog: PreviewVoiceCatalog(),
            clock: FixedClock(now: now),
            uuidGenerator: FixedUUIDGenerator(uuid: UUID(uuidString: "99999999-0000-0000-0000-000000000001")!)
        )
    }
}

extension ViewModelFactory {
    static func preview(decks: [Deck] = PreviewFixtures.decks) -> ViewModelFactory {
        ViewModelFactory(dependencies: .preview(decks: decks))
    }
}
#endif
