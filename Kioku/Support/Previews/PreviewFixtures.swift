#if DEBUG
import Foundation

enum PreviewFixtures {
    static let now = Date(timeIntervalSinceReferenceDate: 800_000_000)

    static let emptyDeckID = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
    static let languageDeckID = UUID(uuidString: "00000000-0000-0000-0000-000000000002")!
    static let longDeckID = UUID(uuidString: "00000000-0000-0000-0000-000000000003")!

    static let emptyDeck = Deck(
        id: emptyDeckID,
        name: "Baralho vazio",
        createdAt: now.addingTimeInterval(-86_400 * 8),
        updatedAt: now.addingTimeInterval(-86_400 * 8),
        isArchived: false
    )

    static let languageDeck = Deck(
        id: languageDeckID,
        name: "Ingles - vocabulario diario",
        speechLanguage: .englishUnitedStates,
        createdAt: now.addingTimeInterval(-86_400 * 18),
        updatedAt: now.addingTimeInterval(-3_600),
        isArchived: false
    )

    static let longNamedDeck = Deck(
        id: longDeckID,
        name: "Japones com frases longas, kanji, expressoes formais e revisoes de viagem",
        speechLanguage: .japaneseJapan,
        createdAt: now.addingTimeInterval(-86_400 * 40),
        updatedAt: now.addingTimeInterval(-86_400),
        isArchived: false
    )

    static let decks = [languageDeck, emptyDeck, longNamedDeck]

    static let shortCard = Card(
        id: UUID(uuidString: "10000000-0000-0000-0000-000000000001")!,
        deckID: languageDeckID,
        front: "Cunning",
        back: "Astuto, esperto",
        createdAt: now.addingTimeInterval(-86_400 * 5),
        updatedAt: now.addingTimeInterval(-86_400 * 2),
        scheduling: SchedulingState(
            dueDate: now.addingTimeInterval(-900),
            lastReviewDate: now.addingTimeInterval(-86_400),
            stability: 2.4,
            difficulty: 5.1,
            learningState: .review,
            learningStep: nil
        )
    )

    static let learningCard = Card(
        id: UUID(uuidString: "10000000-0000-0000-0000-000000000002")!,
        deckID: languageDeckID,
        front: "To figure out",
        back: "Entender ou descobrir algo depois de pensar sobre o assunto.",
        createdAt: now.addingTimeInterval(-86_400 * 4),
        updatedAt: now.addingTimeInterval(-3_600),
        scheduling: SchedulingState(
            dueDate: now.addingTimeInterval(-120),
            lastReviewDate: now.addingTimeInterval(-1_800),
            stability: 0.6,
            difficulty: 6.2,
            learningState: .learning,
            learningStep: 1
        )
    )

    static let futureCard = Card(
        id: UUID(uuidString: "10000000-0000-0000-0000-000000000003")!,
        deckID: languageDeckID,
        front: "Serendipity",
        back: "Uma descoberta feliz e inesperada.",
        createdAt: now.addingTimeInterval(-86_400 * 12),
        updatedAt: now.addingTimeInterval(-86_400 * 3),
        scheduling: SchedulingState(
            dueDate: now.addingTimeInterval(86_400 * 3),
            lastReviewDate: now.addingTimeInterval(-86_400 * 3),
            stability: 8.7,
            difficulty: 4.4,
            learningState: .review,
            learningStep: nil
        )
    )

    static let longCard = Card(
        id: UUID(uuidString: "10000000-0000-0000-0000-000000000004")!,
        deckID: longDeckID,
        front: "Explique a diferenca entre usar uma frase curta decorada e construir uma resposta natural em uma conversa real.",
        back: """
        Uma frase decorada funciona como um bloco pronto.

        Uma resposta natural exige escolher palavras pelo contexto, ajustar o tom e responder ao que a outra pessoa acabou de dizer.
        """,
        createdAt: now.addingTimeInterval(-86_400 * 20),
        updatedAt: now.addingTimeInterval(-86_400 * 6),
        scheduling: SchedulingState(
            dueDate: now.addingTimeInterval(-86_400),
            lastReviewDate: now.addingTimeInterval(-86_400 * 7),
            stability: 5.2,
            difficulty: 7.3,
            learningState: .relearning,
            learningStep: 0
        )
    )

    static let specialCharactersCard = Card(
        id: UUID(uuidString: "10000000-0000-0000-0000-000000000005")!,
        deckID: longDeckID,
        front: "こんにちは - cafe - resume - naive",
        back: "Saudacao em japones e palavras com acentos removidos para validar largura e quebra.",
        createdAt: now.addingTimeInterval(-86_400 * 3),
        updatedAt: now.addingTimeInterval(-86_400),
        scheduling: SchedulingState.new(dueDate: now.addingTimeInterval(-60))
    )

    static let cards = [shortCard, learningCard, futureCard, longCard, specialCharactersCard]

    static let reviews = [
        Review(
            id: UUID(uuidString: "20000000-0000-0000-0000-000000000001")!,
            cardID: shortCard.id,
            reviewedAt: now.addingTimeInterval(-86_400 * 3),
            rating: .good,
            previousScheduling: SchedulingState.new(dueDate: now.addingTimeInterval(-86_400 * 3)),
            resultingScheduling: shortCard.scheduling
        ),
        Review(
            id: UUID(uuidString: "20000000-0000-0000-0000-000000000002")!,
            cardID: shortCard.id,
            reviewedAt: now.addingTimeInterval(-86_400),
            rating: .hard,
            previousScheduling: shortCard.scheduling,
            resultingScheduling: shortCard.scheduling
        )
    ]

    static var shortCardDetails: CardDetails {
        makeDetails(
            card: shortCard,
            deck: languageDeck,
            reviewHistory: [
                CardReviewDetails(
                    id: reviews[0].id,
                    reviewedAt: reviews[0].reviewedAt,
                    rating: reviews[0].rating,
                    previousLearningState: .new,
                    resultingLearningState: .review,
                    previousStability: 0,
                    resultingStability: shortCard.scheduling.stability,
                    previousDifficulty: 0,
                    resultingDifficulty: shortCard.scheduling.difficulty
                ),
                CardReviewDetails(
                    id: reviews[1].id,
                    reviewedAt: reviews[1].reviewedAt,
                    rating: reviews[1].rating,
                    previousLearningState: .review,
                    resultingLearningState: .review,
                    previousStability: 2.1,
                    resultingStability: shortCard.scheduling.stability,
                    previousDifficulty: 4.8,
                    resultingDifficulty: shortCard.scheduling.difficulty
                )
            ]
        )
    }

    static var learningCardDetails: CardDetails {
        makeDetails(card: learningCard, deck: languageDeck, reviewHistory: [])
    }

    static var longCardDetails: CardDetails {
        makeDetails(card: longCard, deck: longNamedDeck, reviewHistory: [])
    }

    static var manyDecks: [Deck] {
        (1...12).map { index in
            Deck(
                id: UUID(uuidString: "30000000-0000-0000-0000-\(String(format: "%012d", index))")!,
                name: "Baralho de exemplo \(index)",
                createdAt: now.addingTimeInterval(TimeInterval(-86_400 * index)),
                updatedAt: now.addingTimeInterval(TimeInterval(-3_600 * index)),
                isArchived: false
            )
        }
    }

    static func summary(for deck: Deck) -> DeckListItemSummary {
        let deckCards = cards.filter { $0.deckID == deck.id }
        let available = deckCards.filter { $0.scheduling.dueDate <= now }.count
        return DeckListItemSummary(totalCards: deckCards.count, cardsAvailableToStudy: available)
    }

    static func detailSummary(for cards: [Card]) -> DeckDetailSummary {
        DeckDetailSummary(
            totalCards: cards.count,
            cardsAvailableToStudy: cards.filter { $0.scheduling.dueDate <= now }.count
        )
    }

    private static func makeDetails(
        card: Card,
        deck: Deck,
        reviewHistory: [CardReviewDetails]
    ) -> CardDetails {
        CardDetails(
            id: card.id,
            front: card.front,
            back: card.back,
            deckName: deck.name,
            createdAt: card.createdAt,
            updatedAt: card.updatedAt,
            scheduling: CardSchedulingDetails(
                learningState: card.scheduling.learningState,
                dueDate: card.scheduling.dueDate,
                lastReviewDate: card.scheduling.lastReviewDate,
                stability: card.scheduling.stability,
                difficulty: card.scheduling.difficulty,
                timeUntilDue: card.scheduling.dueDate.timeIntervalSince(now),
                timeSinceLastReview: card.scheduling.lastReviewDate.map { now.timeIntervalSince($0) }
            ),
            reviewHistory: reviewHistory,
            reviewSummary: CardReviewSummary(
                totalCount: reviewHistory.count,
                againCount: reviewHistory.filter { $0.rating == .again }.count,
                hardCount: reviewHistory.filter { $0.rating == .hard }.count,
                goodCount: reviewHistory.filter { $0.rating == .good }.count,
                easyCount: reviewHistory.filter { $0.rating == .easy }.count
            )
        )
    }
}
#endif
