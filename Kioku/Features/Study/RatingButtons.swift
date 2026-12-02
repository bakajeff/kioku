import SwiftUI

/// The four answer buttons shown after the answer is revealed, each with its next interval.
struct RatingButtons: View {
    let intervals: [ReviewRating: TimeInterval]
    let isReviewing: Bool
    let answer: (ReviewRating) async -> Void

    @State private var pendingRating: ReviewRating?

    var body: some View {
        GlassEffectContainer(spacing: 8) {
            HStack(spacing: 8) {
                ForEach(ReviewRating.allCases, id: \.self) { rating in
                    ratingButton(rating)
                }
            }
            // Keeps every button as tall as the tallest one.
            .fixedSize(horizontal: false, vertical: true)
        }
        .disabled(isReviewing)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("How well did you remember?")
        .accessibilityIdentifier("study.ratingButtons")
    }

    private func ratingButton(_ rating: ReviewRating) -> some View {
        Button {
            Task {
                pendingRating = rating
                defer { pendingRating = nil }
                await answer(rating)
            }
        } label: {
            VStack(spacing: 2) {
                // Longer titles, such as "Não lembrei", wrap instead of truncating.
                Text(rating.localizedTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(rating.tint)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)

                if let interval = intervals[rating] {
                    Text(interval.shortReviewInterval)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                        .lineLimit(1)
                }
            }
            .minimumScaleFactor(0.85)
            .padding(.horizontal, 4)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .opacity(pendingRating == rating ? 0 : 1)
            .overlay {
                if pendingRating == rating {
                    ProgressView()
                }
            }
            .contentShape(.capsule)
        }
        // The system glass button style pads too much for four buttons in a row.
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .capsule)
        .keyboardShortcut(KeyEquivalent(Character(String(rating.rawValue))), modifiers: [])
        .accessibilityValue(Text(intervals[rating]?.shortReviewInterval ?? ""))
        .accessibilityIdentifier("study.rating.\(rating.identifier)")
    }
}

private extension ReviewRating {
    var identifier: String {
        switch self {
        case .again:
            "again"
        case .hard:
            "hard"
        case .good:
            "good"
        case .easy:
            "easy"
        }
    }
}

#Preview {
    RatingButtons(
        intervals: [.again: 60, .hard: 300, .good: 86_400, .easy: 345_600],
        isReviewing: false,
        answer: { _ in }
    )
    .padding()
}
