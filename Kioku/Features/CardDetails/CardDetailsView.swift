import SwiftUI

struct CardDetailsView: View {
    @State var viewModel: CardDetailsViewModel
    var loadsOnAppear = true
    @State private var isSchedulingDetailsExpanded = false
    @State private var isCardInformationExpanded = false

    var body: some View {
        Group {
            if viewModel.isLoading && viewModel.details == nil {
                ProgressView("Loading Card")
                    .accessibilityIdentifier("cardDetails.loading")
            } else if let details = viewModel.details {
                detailsContent(details)
            } else {
                ContentUnavailableView("Details Unavailable", systemImage: "doc.text.magnifyingglass")
                    .accessibilityIdentifier("cardDetails.unavailable")
            }
        }
        .navigationTitle("Card")
        .navigationBarTitleDisplayMode(.inline)
        .disabled(viewModel.isLoading)
        .localizedErrorAlert(viewModel.errorMessage) {
            viewModel.errorMessage = nil
        }
        .task {
            guard loadsOnAppear else {
                return
            }

            await viewModel.load()
        }
    }

    private func detailsContent(_ details: CardDetails) -> some View {
        List {
            cardContent(details)
            reviewOverview(details)
            reviewHistory(details.reviewHistory)
            additionalDetails(details)
        }
        .listStyle(.insetGrouped)
        .accessibilityIdentifier("cardDetails.content")
    }

    private func cardContent(_ details: CardDetails) -> some View {
        Section {
            VStack(alignment: .leading, spacing: 16) {
                cardText("Front", value: details.front, identifier: "cardDetails.front")

                Divider()

                cardText(
                    "Back",
                    value: details.back.isEmpty ? String(localized: "No back") : details.back,
                    isPlaceholder: details.back.isEmpty,
                    identifier: "cardDetails.back"
                )
            }
            .padding(.vertical, 8)
        }
    }

    private func cardText(
        _ title: LocalizedStringKey,
        value: String,
        isPlaceholder: Bool = false,
        identifier: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)

            Text(value)
                .font(.title3)
                .foregroundStyle(isPlaceholder ? .secondary : .primary)
                .italic(isPlaceholder)
                .frame(maxWidth: .infinity, alignment: .leading)
                .textSelection(.enabled)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(identifier)
    }

    private func reviewOverview(_ details: CardDetails) -> some View {
        Section("Review") {
            LabeledContent("Status") {
                Text(details.scheduling.learningState.localizedTitle)
                    .foregroundStyle(.tint)
            }
            .accessibilityIdentifier("cardDetails.scheduling.state")

            LabeledContent("Next Review") {
                VStack(alignment: .trailing, spacing: 2) {
                    Text(details.scheduling.dueDate, format: .dateTime.day().month().year().hour().minute())
                    Text(intervalUntilText(details.scheduling.timeUntilDue))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            LabeledContent("Reviews", value: details.reviewSummary.totalCount.formatted())

            LabeledContent("Last Result") {
                if let lastReview = details.reviewHistory.last {
                    Text(lastReview.rating.localizedTitle)
                } else {
                    Text("Never")
                        .foregroundStyle(.secondary)
                }
            }

            if !details.reviewHistory.isEmpty {
                DisclosureGroup("Rating Breakdown") {
                    ratingCount("Again", value: details.reviewSummary.againCount)
                    ratingCount("Hard", value: details.reviewSummary.hardCount)
                    ratingCount("Good", value: details.reviewSummary.goodCount)
                    ratingCount("Easy", value: details.reviewSummary.easyCount)
                }
            }
        }
    }

    private func ratingCount(_ title: LocalizedStringKey, value: Int) -> some View {
        LabeledContent(title, value: value.formatted())
    }

    private func reviewHistory(_ reviews: [CardReviewDetails]) -> some View {
        Section("Review History") {
            if reviews.isEmpty {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("No Reviews")
                        Text("This card has not been reviewed yet.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: "clock.badge.questionmark")
                        .foregroundStyle(.secondary)
                }
                .accessibilityIdentifier("cardDetails.history.empty")
            } else {
                ForEach(reviews.reversed()) { review in
                    reviewHistoryRow(review)
                }
            }
        }
    }

    private func reviewHistoryRow(_ review: CardReviewDetails) -> some View {
        DisclosureGroup {
            VStack(spacing: 8) {
                LabeledContent(
                    "State",
                    value: stateTransitionText(
                        from: review.previousLearningState,
                        to: review.resultingLearningState
                    )
                )
                LabeledContent(
                    "Stability",
                    value: valueTransitionText(
                        from: review.previousStability,
                        to: review.resultingStability
                    )
                )
                LabeledContent(
                    "Difficulty",
                    value: valueTransitionText(
                        from: review.previousDifficulty,
                        to: review.resultingDifficulty
                    )
                )
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding(.top, 8)
        } label: {
            HStack(spacing: 12) {
                Text(review.reviewedAt, format: .dateTime.day().month().year().hour().minute())
                    .foregroundStyle(.primary)

                Spacer()

                Text(review.rating.localizedTitle)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(review.rating.tint)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(review.rating.tint.opacity(0.12), in: .capsule)
            }
        }
        .accessibilityIdentifier("cardDetails.history.\(review.id.uuidString)")
    }

    private func additionalDetails(_ details: CardDetails) -> some View {
        Section("More Details") {
            DisclosureGroup(
                "Scheduling Details",
                isExpanded: $isSchedulingDetailsExpanded
            ) {
                if isSchedulingDetailsExpanded {
                    Group {
                        LabeledContent("Last Review") {
                            if let lastReviewDate = details.scheduling.lastReviewDate {
                                Text(lastReviewDate, format: .dateTime.day().month().year().hour().minute())
                            } else {
                                Text("Never")
                            }
                        }

                        if let timeSinceLastReview = details.scheduling.timeSinceLastReview {
                            LabeledContent("Since Last Review", value: durationText(timeSinceLastReview))
                        }

                        LabeledContent("Stability", value: formattedNumber(details.scheduling.stability))
                        LabeledContent("Difficulty", value: formattedNumber(details.scheduling.difficulty))
                    }
                    .transition(.identity)
                }
            }

            DisclosureGroup(
                "Card Information",
                isExpanded: $isCardInformationExpanded
            ) {
                if isCardInformationExpanded {
                    Group {
                        LabeledContent("Deck", value: details.deckName)
                        LabeledContent("Created") {
                            Text(details.createdAt, format: .dateTime.day().month().year().hour().minute())
                        }
                        LabeledContent("Last Modified") {
                            Text(details.updatedAt, format: .dateTime.day().month().year().hour().minute())
                        }
                        LabeledContent("ID") {
                            Text(details.id.uuidString)
                                .font(.caption.monospaced())
                                .textSelection(.enabled)
                        }
                    }
                    .transition(.identity)
                }
            }
        }
    }

    private func formattedNumber(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(2)))
    }

    private func intervalUntilText(_ interval: TimeInterval) -> String {
        if interval < 0 {
            return String(
                localized: "Overdue by \(durationText(abs(interval)))",
                comment: "Relative due date for a card that is overdue."
            )
        }

        return String(
            localized: "In \(durationText(interval))",
            comment: "Relative due date for a card that is due in the future."
        )
    }

    private func durationText(_ interval: TimeInterval) -> String {
        let seconds = Int(interval.rounded())
        let formatter = DateComponentsFormatter()
        formatter.unitsStyle = .abbreviated
        formatter.maximumUnitCount = 1
        formatter.allowedUnits = if seconds < 60 {
            [.second]
        } else if seconds < 3_600 {
            [.minute]
        } else if seconds < 86_400 {
            [.hour]
        } else {
            [.day]
        }

        return formatter.string(from: TimeInterval(seconds)) ?? String(
            localized: "\(seconds) seconds",
            comment: "Fallback duration in seconds."
        )
    }

    private func stateTransitionText(from previous: LearningState, to resulting: LearningState) -> String {
        String(
            localized: "\(String(localized: previous.localizedTitle)) → \(String(localized: resulting.localizedTitle))",
            comment: "Learning state transition in review history."
        )
    }

    private func valueTransitionText(from previous: Double, to resulting: Double) -> String {
        "\(formattedNumber(previous)) → \(formattedNumber(resulting))"
    }
}

private extension LearningState {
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

private extension ReviewRating {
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

    var tint: Color {
        switch self {
        case .again:
            .red
        case .hard:
            .orange
        case .good:
            .blue
        case .easy:
            .green
        }
    }
}

#if DEBUG
#Preview("Card Detail - With History") {
    NavigationStack {
        CardDetailsView(
            viewModel: .preview(details: PreviewFixtures.shortCardDetails),
            loadsOnAppear: false
        )
    }
}

#Preview("Card Detail - No History") {
    NavigationStack {
        CardDetailsView(
            viewModel: .preview(details: PreviewFixtures.learningCardDetails),
            loadsOnAppear: false
        )
    }
}

#Preview("Card Detail - Long Content") {
    NavigationStack {
        CardDetailsView(
            viewModel: .preview(details: PreviewFixtures.longCardDetails),
            loadsOnAppear: false
        )
    }
}

#Preview("Card Detail - Loading") {
    NavigationStack {
        CardDetailsView(
            viewModel: .preview(isLoading: true),
            loadsOnAppear: false
        )
    }
}

#Preview("Card Detail - Error") {
    NavigationStack {
        CardDetailsView(
            viewModel: .preview(errorMessage: "Unable to load card details."),
            loadsOnAppear: false
        )
    }
}
#endif
