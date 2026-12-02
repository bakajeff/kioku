import SwiftUI

extension ReviewRating {
    var localizedTitle: LocalizedStringResource {
        switch self {
        case .again:
            "Again"
        case .hard:
            "Hard"
        case .good:
            "Good"
        case .easy:
            "Easy"
        }
    }

    /// One color per rating, shared by the study buttons and the review history.
    var tint: Color {
        switch self {
        case .again:
            .red
        case .hard:
            .orange
        case .good:
            .green
        case .easy:
            .blue
        }
    }
}

extension LearningState {
    var localizedTitle: LocalizedStringResource {
        switch self {
        case .new:
            "New"
        case .learning:
            "Learning"
        case .review:
            "Review"
        case .relearning:
            "Relearning"
        }
    }
}

extension TimeInterval {
    /// A short duration such as "10 min" or "3 days", used for review intervals.
    var shortReviewInterval: String {
        guard self >= 60 else {
            return String(localized: "<1 min", comment: "Review interval shorter than a minute.")
        }

        let unit: Duration.UnitsFormatStyle.Unit = if self < 3_600 {
            .minutes
        } else if self < 86_400 {
            .hours
        } else {
            .days
        }

        return Duration.seconds(self).formatted(
            .units(allowed: [unit], width: .abbreviated, maximumUnitCount: 1)
        )
    }
}
