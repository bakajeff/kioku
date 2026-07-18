import Foundation
import enum FSRS.CardState
import enum FSRS.Rating
import struct FSRS.Card

struct FSRSScheduler: Sendable {
    private let configuration: SchedulerConfiguration
    private let weights = [
        0.4072, 1.1829, 3.1262, 15.4722, 7.2102, 0.5316, 1.0651, 0.0234, 1.616,
        0.1544, 1.0824, 1.9813, 0.0953, 0.2975, 2.2042, 0.2407, 2.9466, 0.5034,
        0.6567,
    ]

    init(configuration: SchedulerConfiguration) {
        self.configuration = configuration
    }

    func schedule(card: FSRSCard, rating: FSRSRating, reviewedAt: Date) -> FSRSCard {
        var current = prepare(card: card, reviewedAt: reviewedAt)

        switch card.state {
        case .new:
            applyNewState(&current, rating: rating, reviewedAt: reviewedAt)
        case .learning, .relearning:
            applyLearningState(&current, previous: card, rating: rating, reviewedAt: reviewedAt)
        case .review:
            applyReviewState(&current, previous: card, rating: rating, reviewedAt: reviewedAt)
        }

        return current
    }

    private func prepare(card: FSRSCard, reviewedAt: Date) -> FSRSCard {
        var current = card
        current.elapsedDays = elapsedDays(from: card.lastReview, to: reviewedAt)
        current.lastReview = reviewedAt
        current.reps += 1
        return current
    }

    private func applyNewState(_ card: inout FSRSCard, rating: FSRSRating, reviewedAt: Date) {
        card.difficulty = initialDifficulty(rating)
        card.stability = initialStability(rating)

        switch rating {
        case .again:
            card.scheduledDays = 0
            card.due = reviewedAt.addingTimeInterval(60)
            card.state = .learning
        case .hard:
            card.scheduledDays = 0
            card.due = reviewedAt.addingTimeInterval(5 * 60)
            card.state = .learning
        case .good:
            card.scheduledDays = 0
            card.due = reviewedAt.addingTimeInterval(10 * 60)
            card.state = .learning
        case .easy:
            let interval = nextInterval(stability: card.stability, elapsedDays: card.elapsedDays)
            card.scheduledDays = Double(interval)
            card.due = reviewedAt.addingTimeInterval(Double(interval) * 86_400)
            card.state = .review
        case .manual:
            break
        }
    }

    private func applyLearningState(
        _ card: inout FSRSCard,
        previous: FSRSCard,
        rating: FSRSRating,
        reviewedAt: Date
    ) {
        card.difficulty = nextDifficulty(difficulty: previous.difficulty, rating: rating)
        card.stability = nextShortTermStability(stability: previous.stability, rating: rating)

        switch rating {
        case .again:
            card.scheduledDays = 0
            card.due = reviewedAt.addingTimeInterval(5 * 60)
            card.state = previous.state
        case .hard:
            card.scheduledDays = 0
            card.due = reviewedAt.addingTimeInterval(10 * 60)
            card.state = previous.state
        case .good:
            let interval = nextInterval(stability: card.stability, elapsedDays: card.elapsedDays)
            card.scheduledDays = Double(interval)
            card.due = reviewedAt.addingTimeInterval(Double(interval) * 86_400)
            card.state = .review
        case .easy:
            let goodStability = nextShortTermStability(stability: previous.stability, rating: .good)
            let goodInterval = nextInterval(stability: goodStability, elapsedDays: card.elapsedDays)
            let easyInterval = max(
                nextInterval(stability: card.stability, elapsedDays: card.elapsedDays),
                goodInterval + 1
            )
            card.scheduledDays = Double(easyInterval)
            card.due = reviewedAt.addingTimeInterval(Double(easyInterval) * 86_400)
            card.state = .review
        case .manual:
            break
        }
    }

    private func applyReviewState(
        _ card: inout FSRSCard,
        previous: FSRSCard,
        rating: FSRSRating,
        reviewedAt: Date
    ) {
        let retrievability = forgettingCurve(
            elapsedDays: card.elapsedDays,
            stability: max(previous.stability, 0.01)
        )
        card.difficulty = nextDifficulty(difficulty: previous.difficulty, rating: rating)

        switch rating {
        case .again:
            card.stability = nextForgetStability(
                difficulty: previous.difficulty,
                stability: previous.stability,
                retrievability: retrievability
            )
            card.scheduledDays = 0
            card.due = reviewedAt.addingTimeInterval(5 * 60)
            card.state = .relearning
            card.lapses += 1
        case .hard, .good, .easy:
            card.stability = nextRecallStability(
                difficulty: previous.difficulty,
                stability: previous.stability,
                retrievability: retrievability,
                rating: rating
            )
            let interval = nextInterval(stability: card.stability, elapsedDays: card.elapsedDays)
            card.scheduledDays = Double(interval)
            card.due = reviewedAt.addingTimeInterval(Double(interval) * 86_400)
            card.state = .review
        case .manual:
            break
        }
    }

    private func initialStability(_ rating: FSRSRating) -> Double {
        max(weights[rating.rawValue - 1], 0.1)
    }

    private func initialDifficulty(_ rating: FSRSRating) -> Double {
        constrainDifficulty(weights[4] - exp((Double(rating.rawValue) - 1) * weights[5]) + 1)
    }

    private func nextDifficulty(difficulty: Double, rating: FSRSRating) -> Double {
        let nextD = difficulty - (weights[6] * Double(rating.rawValue - 3))
        return constrainDifficulty(meanReversion(initValue: initialDifficulty(.easy), current: nextD))
    }

    private func constrainDifficulty(_ difficulty: Double) -> Double {
        min(max(difficulty.rounded(toPlaces: 8), 1.0), 10.0)
    }

    private func meanReversion(initValue: Double, current: Double) -> Double {
        (weights[7] * initValue + (1 - weights[7]) * current).rounded(toPlaces: 8)
    }

    private func nextShortTermStability(stability: Double, rating: FSRSRating) -> Double {
        let value = stability * exp(weights[17] * (Double(rating.rawValue) - 3 + weights[18]))
        return clamp(value, min: 0.01, max: 36_500).rounded(toPlaces: 8)
    }

    private func nextRecallStability(
        difficulty: Double,
        stability: Double,
        retrievability: Double,
        rating: FSRSRating
    ) -> Double {
        let hardPenalty = rating == .hard ? weights[15] : 1
        let easyBound = rating == .easy ? weights[16] : 1
        let value = stability * (
            1 + exp(weights[8]) * (11 - difficulty) * pow(stability, -weights[9]) *
            (exp((1 - retrievability) * weights[10]) - 1) * hardPenalty * easyBound
        )
        return clamp(value, min: 0.01, max: 36_500).rounded(toPlaces: 8)
    }

    private func nextForgetStability(
        difficulty: Double,
        stability: Double,
        retrievability: Double
    ) -> Double {
        let value = weights[11] * pow(difficulty, -weights[12]) *
            (pow(stability + 1, weights[13]) - 1) *
            exp(weights[14] * (1 - retrievability))
        return clamp(value, min: 0.01, max: 36_500).rounded(toPlaces: 8)
    }

    private func forgettingCurve(elapsedDays: Double, stability: Double) -> Double {
        pow(1 + ((19.0 / 81.0 * elapsedDays) / stability), -0.5).rounded(toPlaces: 8)
    }

    private func nextInterval(stability: Double, elapsedDays: Double) -> Int {
        let modifier = intervalModifier()
        let interval = min(
            max(1, round(stability * modifier)),
            Double(configuration.maximumInterval)
        )

        return Int(interval)
    }

    private func intervalModifier() -> Double {
        ((pow(configuration.desiredRetention, -2) - 1) / (19.0 / 81.0)).rounded(toPlaces: 8)
    }

    private func elapsedDays(from lastReviewDate: Date?, to reviewedAt: Date) -> Double {
        guard let lastReviewDate else {
            return 0
        }

        return max(floor(reviewedAt.timeIntervalSince(lastReviewDate) / 86_400), 0)
    }

    private func clamp(_ value: Double, min minimum: Double, max maximum: Double) -> Double {
        Swift.min(Swift.max(value, minimum), maximum)
    }
}

private extension Double {
    func rounded(toPlaces places: Int) -> Double {
        Double(String(format: "%.\(places)f", self)) ?? self
    }
}
