import SwiftUI

struct CardDetailsView: View {
    @State var viewModel: CardDetailsViewModel
    var loadsOnAppear = true
    /// Lets the screen below refresh its list after the card is edited here.
    var onUpdate: () -> Void = {}

    @State private var isEditing = false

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
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") {
                    isEditing = true
                }
                .disabled(viewModel.details == nil)
                .accessibilityIdentifier("cardDetails.edit")
            }
        }
        .sheet(isPresented: $isEditing) {
            if let card = viewModel.details?.card {
                CardEditorView(title: "Edit Card", front: card.front, back: card.back) { front, back in
                    let isSaved = await viewModel.updateCard(front: front, back: back)
                    if isSaved {
                        onUpdate()
                    }
                    return isSaved
                }
            }
        }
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
        let card = details.card

        return List {
            Section("Front") {
                FormattedText(card.front, rendering: RichTextRendering(textStyle: .title3, weight: .semibold))
                    .textSelection(.enabled)
                    .accessibilityIdentifier("cardDetails.front")
            }

            Section("Back") {
                Group {
                    if card.back == .empty {
                        Text("No answer")
                            .foregroundStyle(.secondary)
                    } else {
                        FormattedText(card.back, rendering: RichTextRendering(textStyle: .body))
                            .textSelection(.enabled)
                    }
                }
                .accessibilityIdentifier("cardDetails.back")
            }

            scheduleSection(card.scheduling, reviewCount: details.reviews.count)
            historySection(details.reviews)
            memorySection(card.scheduling)
            infoSection(card, deckName: details.deckName)
        }
        .accessibilityIdentifier("cardDetails.content")
    }

    private func scheduleSection(_ scheduling: SchedulingState, reviewCount: Int) -> some View {
        Section("Schedule") {
            LabeledContent("Next Review") {
                // Redrawn every minute, so a card that becomes due while the screen is open says so.
                TimelineView(.everyMinute) { context in
                    let isDue = scheduling.dueDate <= context.date
                    Text(isDue ? String(localized: "Due now", comment: "Card is ready to be reviewed.")
                        : scheduling.dueDate.formatted(.relative(presentation: .named)))
                        .foregroundStyle(isDue ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                }
            }

            LabeledContent("Status") {
                Text(scheduling.learningState.localizedTitle)
            }
            .accessibilityIdentifier("cardDetails.scheduling.state")

            LabeledContent("Reviews", value: reviewCount, format: .number)
        }
    }

    private func historySection(_ reviews: [Review]) -> some View {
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

    private func memorySection(_ scheduling: SchedulingState) -> some View {
        Section {
            LabeledContent("Stability") {
                Text(stabilityText(scheduling.stability))
            }
            LabeledContent("Difficulty") {
                Text(scheduling.difficulty, format: .number.precision(.fractionLength(1)))
            }
        } header: {
            Text("Memory")
        } footer: {
            Text("Stability is how long you’re likely to remember this card. Difficulty ranges from 1 to 10.")
        }
    }

    private func infoSection(_ card: Card, deckName: String) -> some View {
        Section("Info") {
            LabeledContent("Deck", value: deckName)
            LabeledContent("Created") {
                Text(card.createdAt, format: .dateTime.day().month().year())
            }
            LabeledContent("Modified") {
                Text(card.updatedAt, format: .dateTime.day().month().year())
            }
        }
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

#Preview("Card Detail - Formatted") {
    NavigationStack {
        CardDetailsView(
            viewModel: .preview(details: PreviewFixtures.formattedCardDetails),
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
