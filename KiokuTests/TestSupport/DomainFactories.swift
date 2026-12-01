import Foundation
@testable import Kioku

nonisolated func makeDeck(
    idValue: Int,
    name: String,
    speechLanguage: SpeechLanguage = .defaultLanguage,
    isArchived: Bool = false
) -> Deck {
    Deck(
        id: UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", idValue))!,
        name: name,
        speechLanguage: speechLanguage,
        createdAt: Date(timeIntervalSince1970: 1_800),
        updatedAt: Date(timeIntervalSince1970: 1_800),
        isArchived: isArchived
    )
}

nonisolated func makeCard(
    idValue: Int,
    deckID: UUID,
    front: String,
    back: String = "Back",
    createdAt: Date = Date(timeIntervalSince1970: 1_800),
    updatedAt: Date = Date(timeIntervalSince1970: 3_600),
    scheduling: SchedulingState? = nil
) -> Card {
    Card(
        id: UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", idValue))!,
        deckID: deckID,
        front: front,
        back: back,
        createdAt: createdAt,
        updatedAt: updatedAt,
        scheduling: scheduling
    )
}

nonisolated func makeSchedulingState(
    dueDate: Date = Date(timeIntervalSince1970: 5_400),
    lastReviewDate: Date? = Date(timeIntervalSince1970: 3_600),
    stability: Double = 2.5,
    difficulty: Double = 3.5,
    learningState: LearningState = .review,
    learningStep: Int? = nil,
    reviewCount: Int = 0,
    lapseCount: Int = 0
) -> SchedulingState {
    SchedulingState(
        dueDate: dueDate,
        lastReviewDate: lastReviewDate,
        stability: stability,
        difficulty: difficulty,
        learningState: learningState,
        learningStep: learningStep,
        reviewCount: reviewCount,
        lapseCount: lapseCount
    )
}

nonisolated func makeReview(
    idValue: Int,
    cardID: UUID,
    reviewedAt: Date = Date(timeIntervalSince1970: 7_200),
    rating: ReviewRating = .good,
    previousScheduling: SchedulingState = makeSchedulingState(),
    resultingScheduling: SchedulingState = makeSchedulingState(
        dueDate: Date(timeIntervalSince1970: 86_400),
        lastReviewDate: Date(timeIntervalSince1970: 7_200),
        stability: 4.5,
        difficulty: 5.5,
        learningState: .review
    )
) -> Review {
    Review(
        id: UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", idValue))!,
        cardID: cardID,
        reviewedAt: reviewedAt,
        rating: rating,
        previousScheduling: previousScheduling,
        resultingScheduling: resultingScheduling
    )
}
