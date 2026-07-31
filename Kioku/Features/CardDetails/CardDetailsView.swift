import SwiftUI

struct CardDetailsView: View {
    @State var viewModel: CardDetailsViewModel
    var loadsOnAppear = true

    var body: some View {
        Group {
            if viewModel.isLoading {
                ProgressView()
                    .accessibilityIdentifier("cardDetails.loading")
            } else if let details = viewModel.details {
                detailsContent(details)
            } else {
                ContentUnavailableView("Details Unavailable", systemImage: "doc.text.magnifyingglass")
                    .accessibilityIdentifier("cardDetails.unavailable")
            }
        }
        .navigationTitle("Details")
        .alert(
            "Error",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { isPresented in
                    if !isPresented {
                        viewModel.errorMessage = nil
                    }
                }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(LocalizedStringKey(viewModel.errorMessage ?? ""))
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
            Section("Card") {
                LabeledContent("Front", value: details.front)
                    .accessibilityIdentifier("cardDetails.front")
                LabeledContent("Back", value: details.back.isEmpty ? String(localized: "No back") : details.back)
                    .accessibilityIdentifier("cardDetails.back")
                LabeledContent("Deck", value: details.deckName)
                LabeledContent("ID", value: details.id.uuidString)
                    .font(.caption)
                LabeledContent("Created") {
                    Text(details.createdAt, format: .dateTime.day().month().year().hour().minute())
                }
                LabeledContent("Last Modified") {
                    Text(details.updatedAt, format: .dateTime.day().month().year().hour().minute())
                }
            }

            Section("Scheduling") {
                LabeledContent("State") {
                    Text(details.scheduling.learningState.localizedTitle)
                }
                    .accessibilityIdentifier("cardDetails.scheduling.state")
                LabeledContent("Next Review") {
                    Text(details.scheduling.dueDate, format: .dateTime.day().month().year().hour().minute())
                }
                LabeledContent("Time Remaining", value: intervalUntilText(details.scheduling.timeUntilDue))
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

            Section("Summary") {
                LabeledContent("Total", value: "\(details.reviewSummary.totalCount)")
                LabeledContent("Again", value: "\(details.reviewSummary.againCount)")
                LabeledContent("Hard", value: "\(details.reviewSummary.hardCount)")
                LabeledContent("Good", value: "\(details.reviewSummary.goodCount)")
                LabeledContent("Easy", value: "\(details.reviewSummary.easyCount)")
            }

            Section("Review History") {
                if details.reviewHistory.isEmpty {
                    ContentUnavailableView("No Reviews", systemImage: "clock.badge.questionmark")
                        .accessibilityIdentifier("cardDetails.history.empty")
                } else {
                    ForEach(details.reviewHistory) { review in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(review.reviewedAt, format: .dateTime.day().month().year().hour().minute())
                                .font(.headline)
                            Text(review.rating.localizedTitle)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)

                            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 6) {
                                GridRow {
                                    Text("State")
                                    Text(stateTransitionText(from: review.previousLearningState, to: review.resultingLearningState))
                                }
                                GridRow {
                                    Text("Stability")
                                    Text("\(formattedNumber(review.previousStability)) -> \(formattedNumber(review.resultingStability))")
                                }
                                GridRow {
                                    Text("Difficulty")
                                    Text("\(formattedNumber(review.previousDifficulty)) -> \(formattedNumber(review.resultingDifficulty))")
                                }
                            }
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
        .accessibilityIdentifier("cardDetails.content")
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
            localized: "\(String(localized: previous.localizedTitle)) -> \(String(localized: resulting.localizedTitle))",
            comment: "Learning state transition in review history."
        )
    }
}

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
}
