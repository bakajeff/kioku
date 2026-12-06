import SwiftUI

/// The four answer buttons shown after the answer is revealed, each with its next interval.
struct RatingButtons: View {
    let intervals: [ReviewRating: TimeInterval]
    let isReviewing: Bool
    let answer: (ReviewRating) async -> Void

    @State private var pendingRating: ReviewRating?

    var body: some View {
        GlassEffectContainer(spacing: 8) {
            // One row while every title fits on a line; on narrow widths, such as the closed
            // iPhone Duo or large text sizes, two rows instead of titles squeezed onto two lines.
            ViewThatFits(in: .horizontal) {
                EqualWidthRow(spacing: 8) {
                    ForEach(ReviewRating.allCases, id: \.self) { rating in
                        ratingButton(rating)
                    }
                }

                Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                    GridRow {
                        ratingButton(.again)
                        ratingButton(.hard)
                    }
                    GridRow {
                        ratingButton(.good)
                        ratingButton(.easy)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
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
                // At the largest text sizes even the two-column grid can be too narrow, so titles
                // still wrap instead of truncating.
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
            .padding(.horizontal, 8)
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

/// Places its subviews in one row of equal columns, each as tall as the tallest subview.
///
/// Its ideal width gives every column the ideal width of the widest subview, so `ViewThatFits`
/// moves on to another layout as soon as one title would have to wrap in an equal column.
private struct EqualWidthRow: Layout {
    var spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard !subviews.isEmpty else {
            return .zero
        }

        let gaps = spacing * CGFloat(subviews.count - 1)
        let width = proposal.width ?? subviews
            .map { $0.sizeThatFits(.unspecified).width }
            .max()! * CGFloat(subviews.count) + gaps
        let column = ProposedViewSize(width: (width - gaps) / CGFloat(subviews.count), height: nil)
        let height = subviews.map { $0.sizeThatFits(column).height }.max()!
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard !subviews.isEmpty else {
            return
        }

        let gaps = spacing * CGFloat(subviews.count - 1)
        let columnWidth = (bounds.width - gaps) / CGFloat(subviews.count)
        for (index, subview) in subviews.enumerated() {
            subview.place(
                at: CGPoint(x: bounds.minX + CGFloat(index) * (columnWidth + spacing), y: bounds.minY),
                proposal: ProposedViewSize(width: columnWidth, height: bounds.height)
            )
        }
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

#Preview("Rating Buttons") {
    RatingButtons(
        intervals: [.again: 60, .hard: 300, .good: 86_400, .easy: 345_600],
        isReviewing: false,
        answer: { _ in }
    )
    .padding()
}

#Preview("Rating Buttons - Narrow") {
    RatingButtons(
        intervals: [.again: 60, .hard: 300, .good: 86_400, .easy: 345_600],
        isReviewing: false,
        answer: { _ in }
    )
    .padding()
    .frame(width: 320)
    .dynamicTypeSize(.xxxLarge)
}
