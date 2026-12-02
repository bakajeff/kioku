import SwiftUI

struct CardDetailsView: View {
    @State var viewModel: CardDetailsViewModel
    var loadsOnAppear = true

    var body: some View {
        Group {
            if viewModel.isLoading && viewModel.details == nil {
                ProgressView()
                    .accessibilityIdentifier("cardDetails.loading")
            } else if let details = viewModel.details {
                detailsContent(details)
            } else {
                ContentUnavailableView("Card Unavailable", systemImage: "rectangle.on.rectangle.slash")
                    .accessibilityIdentifier("cardDetails.unavailable")
            }
        }
        .navigationTitle("Card")
        .navigationBarTitleDisplayMode(.inline)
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
            Section("Front") {
                Text(details.front)
                    .font(.title3.weight(.semibold))
                    .textSelection(.enabled)
                    .accessibilityIdentifier("cardDetails.front")
            }

            Section("Back") {
                Group {
                    if details.back.isEmpty {
                        Text("No answer")
                            .foregroundStyle(.secondary)
                    } else {
                        Text(details.back)
                            .textSelection(.enabled)
                    }
                }
                .accessibilityIdentifier("cardDetails.back")
            }

            scheduleSection(details)
            historySection(details.reviewHistory)
            memorySection(details)
            infoSection(details)
        }
        .accessibilityIdentifier("cardDetails.content")
    }

    private func scheduleSection(_ details: CardDetails) -> some View {
        Section("Schedule") {
            LabeledContent("Next Review") {
                Text(nextReviewText(details.scheduling))
                    .foregroundStyle(details.scheduling.timeUntilDue <= 0 ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
            }

            LabeledContent("Status") {
                Text(details.scheduling.learningState.localizedTitle)
            }
            .accessibilityIdentifier("cardDetails.scheduling.state")

            LabeledContent("Reviews", value: details.reviewSummary.totalCount, format: .number)
        }
    }

    private func historySection(_ reviews: [CardReviewDetails]) -> some View {
        Section("History") {
            if reviews.isEmpty {
                Text("Not reviewed yet")
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("cardDetails.history.empty")
            } else {
                ForEach(reviews.reversed()) { review in
                    LabeledContent {
                        Text(review.reviewedAt, format: .dateTime.month(.abbreviated).day().hour().minute())
                    } label: {
                        Label {
                            Text(review.rating.localizedTitle)
                        } icon: {
                            Image(systemName: "circle.fill")
                                .font(.caption2)
                                .foregroundStyle(review.rating.tint)
                        }
                    }
                    .accessibilityIdentifier("cardDetails.history.\(review.id.uuidString)")
                }
            }
        }
    }

    private func memorySection(_ details: CardDetails) -> some View {
        Section {
            LabeledContent("Stability") {
                Text(stabilityText(details.scheduling.stability))
            }
            LabeledContent("Difficulty") {
                Text(details.scheduling.difficulty, format: .number.precision(.fractionLength(1)))
            }
        } header: {
            Text("Memory")
        } footer: {
            Text("Stability is how long you’re likely to remember this card. Difficulty ranges from 1 to 10.")
        }
    }

    private func infoSection(_ details: CardDetails) -> some View {
        Section("Info") {
            LabeledContent("Deck", value: details.deckName)
            LabeledContent("Created") {
                Text(details.createdAt, format: .dateTime.day().month().year())
            }
            LabeledContent("Modified") {
                Text(details.updatedAt, format: .dateTime.day().month().year())
            }
        }
    }

    private func nextReviewText(_ scheduling: CardSchedulingDetails) -> String {
        guard scheduling.timeUntilDue > 0 else {
            return String(localized: "Due now", comment: "Card is ready to be reviewed.")
        }

        return scheduling.dueDate.formatted(.relative(presentation: .named))
    }

    private func stabilityText(_ days: Double) -> String {
        Duration.seconds(days * 86_400).formatted(
            .units(allowed: [.days], width: .wide, maximumUnitCount: 1, fractionalPart: .hide)
        )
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
