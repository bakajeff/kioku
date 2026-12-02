import SwiftUI

/// A full-screen study session: one card at a time, tap to reveal, then rate.
struct StudyView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State var viewModel: StudyViewModel
    @State private var pendingRating: ReviewRating?
    var startsOnAppear = true

    var body: some View {
        NavigationStack {
            content
                .navigationTitle(navigationTitle)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { toolbarContent }
                .background(Color(uiColor: .systemGroupedBackground))
        }
        .sensoryFeedback(.selection, trigger: viewModel.isAnswerRevealed) { wasRevealed, isRevealed in
            !wasRevealed && isRevealed
        }
        .sensoryFeedback(.success, trigger: viewModel.isFinished) { wasFinished, isFinished in
            !wasFinished && isFinished
        }
        .localizedErrorAlert(viewModel.errorMessage) {
            viewModel.errorMessage = nil
        }
        .task {
            guard startsOnAppear else {
                return
            }

            await viewModel.start()
        }
        .task(id: viewModel.nextReviewDate) {
            guard viewModel.isWaiting else {
                return
            }

            await viewModel.resumeWhenNextCardIsDue()
        }
        .onDisappear {
            viewModel.stopSpeaking()
        }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading {
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityIdentifier("study.loading")
        } else if viewModel.isEmpty {
            ContentUnavailableView {
                Label("All Caught Up", systemImage: "checkmark.circle")
            } description: {
                Text("No cards are due right now.")
            } actions: {
                doneButton
            }
            .accessibilityIdentifier("study.empty")
        } else if viewModel.isWaiting {
            waitingState
        } else if viewModel.isFinished {
            ContentUnavailableView {
                Label("Session Complete", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            } description: {
                Text(finishedSummaryText)
            } actions: {
                doneButton
            }
            .accessibilityIdentifier("study.finished")
        } else if let card = viewModel.currentCard {
            studyContent(card)
        }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        if !viewModel.isFinished && !viewModel.isEmpty {
            ToolbarItem(placement: .cancellationAction) {
                Button(role: .close) {
                    dismiss()
                }
                .accessibilityIdentifier("study.close")
            }
        }

        if viewModel.currentCard != nil {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    Task {
                        await viewModel.speakCurrentCardFront()
                    }
                } label: {
                    Label("Listen", systemImage: "speaker.wave.2")
                }
                .accessibilityHint("Reads the front of the card aloud")
                .accessibilityIdentifier("study.speakFront")
            }
        }
    }

    // MARK: - Card

    private func studyContent(_ card: Card) -> some View {
        VStack(spacing: 0) {
            ProgressView(value: Double(viewModel.reviewedCount), total: Double(max(viewModel.totalCount, 1)))
                .accessibilityLabel("Progress")
                .accessibilityValue(Text(progressText))
                .accessibilityIdentifier("study.progress")
                .padding(.horizontal, 20)
                .padding(.top, 4)

            FlashcardView(
                card: card,
                isAnswerRevealed: viewModel.isAnswerRevealed,
                reveal: revealAnswer
            )
            .id(card.id)
            .transition(cardTransition)
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 12)
        }
        .frame(maxWidth: 720)
        .frame(maxWidth: .infinity)
        .animation(reduceMotion ? nil : .smooth(duration: 0.3), value: card.id)
        .safeAreaInset(edge: .bottom) {
            answerControls
                .frame(maxWidth: 560)
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
        }
    }

    private var cardTransition: AnyTransition {
        reduceMotion
            ? .opacity
            : .asymmetric(
                insertion: .move(edge: .trailing).combined(with: .opacity),
                removal: .move(edge: .leading).combined(with: .opacity)
            )
    }

    @ViewBuilder
    private var answerControls: some View {
        if viewModel.isAnswerRevealed {
            ratingButtons
                .transition(.opacity)
        } else {
            Button(action: revealAnswer) {
                Text("Show Answer")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.glassProminent)
            .controlSize(.large)
            .keyboardShortcut(.space, modifiers: [])
            .accessibilityIdentifier("study.revealAnswer")
            .transition(.opacity)
        }
    }

    private var ratingButtons: some View {
        GlassEffectContainer(spacing: 8) {
            HStack(spacing: 8) {
                ForEach(ReviewRating.allCases, id: \.self) { rating in
                    ratingButton(rating)
                }
            }
            // Keeps every button as tall as the tallest one.
            .fixedSize(horizontal: false, vertical: true)
        }
        .disabled(viewModel.isReviewing)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("How well did you remember?")
        .accessibilityIdentifier("study.ratingButtons")
    }

    private func ratingButton(_ rating: ReviewRating) -> some View {
        Button {
            Task {
                pendingRating = rating
                defer { pendingRating = nil }
                await viewModel.answer(rating)
            }
        } label: {
            VStack(spacing: 2) {
                // Longer titles, such as "Não lembrei", wrap instead of truncating.
                Text(rating.localizedTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(rating.tint)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)

                if let interval = viewModel.ratingIntervals[rating] {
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
        .accessibilityValue(Text(viewModel.ratingIntervals[rating]?.shortReviewInterval ?? ""))
        .accessibilityIdentifier("study.rating.\(rating.identifier)")
    }

    // MARK: - States

    private var waitingState: some View {
        ContentUnavailableView {
            Label("Up Next Soon", systemImage: "clock")
        } description: {
            VStack(spacing: 8) {
                Text("Cards you just missed come back after a short break.")

                if let nextReviewDate = viewModel.nextReviewDate {
                    Text(timerInterval: Date.now...max(nextReviewDate, .now), countsDown: true)
                        .font(.title2.monospacedDigit().weight(.semibold))
                        .foregroundStyle(.primary)
                }
            }
        } actions: {
            Button("End Session") {
                dismiss()
            }
            .buttonStyle(.glass)
        }
        .accessibilityIdentifier("study.waiting")
    }

    private var doneButton: some View {
        Button("Done") {
            dismiss()
        }
        .buttonStyle(.glassProminent)
    }

    // MARK: - Helpers

    private func revealAnswer() {
        withAnimation(reduceMotion ? nil : .snappy) {
            viewModel.revealAnswer()
        }
    }

    private var navigationTitle: String {
        guard viewModel.currentCard != nil else {
            return ""
        }

        return progressText
    }

    private var progressText: String {
        String(
            localized: "\(min(viewModel.reviewedCount + 1, viewModel.totalCount)) of \(viewModel.totalCount)",
            comment: "Position of the current card in the study session. Example: 2 of 10."
        )
    }

    private var finishedSummaryText: String {
        String(
            localized: "You reviewed \(viewModel.totalCount) cards.",
            comment: "Summary shown when a study session is completed."
        )
    }
}

/// The card surface: the front, and once revealed, the back below a divider.
private struct FlashcardView: View {
    let card: Card
    let isAnswerRevealed: Bool
    let reveal: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                Text(card.front)
                    .font(.title.weight(.semibold))
                    .accessibilityIdentifier("study.card.front")

                if isAnswerRevealed {
                    Divider()

                    Group {
                        if card.back.isEmpty {
                            Text("No answer")
                                .foregroundStyle(.secondary)
                        } else {
                            Text(card.back)
                        }
                    }
                    .font(.title3)
                    .accessibilityIdentifier("study.card.back")
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(28)
        }
        .defaultScrollAnchor(.center, for: .alignment)
        .scrollBounceBehavior(.basedOnSize)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            Color(uiColor: .secondarySystemGroupedBackground),
            in: .rect(cornerRadius: 32, style: .continuous)
        )
        .contentShape(.rect(cornerRadius: 32, style: .continuous))
        .onTapGesture {
            if !isAnswerRevealed {
                reveal()
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityAction(named: "Show Answer") {
            reveal()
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

#if DEBUG
#Preview("Study - Question Hidden") {
    StudyView(
        viewModel: .preview(currentCard: PreviewFixtures.shortCard, totalCount: 3),
        startsOnAppear: false
    )
}

#Preview("Study - Answer Revealed") {
    StudyView(
        viewModel: .preview(
            currentCard: PreviewFixtures.shortCard,
            reviewedCount: 1,
            totalCount: 3,
            isAnswerRevealed: true
        ),
        startsOnAppear: false
    )
}

#Preview("Study - Long Content") {
    StudyView(
        viewModel: .preview(
            currentCard: PreviewFixtures.longCard,
            totalCount: 2,
            isAnswerRevealed: true
        ),
        startsOnAppear: false
    )
}

#Preview("Study - Loading") {
    StudyView(
        viewModel: .preview(isLoading: true),
        startsOnAppear: false
    )
}

#Preview("Study - Empty") {
    StudyView(
        viewModel: .preview(currentCard: nil, totalCount: 0),
        startsOnAppear: false
    )
}

#Preview("Study - Error") {
    StudyView(
        viewModel: .preview(
            currentCard: PreviewFixtures.shortCard,
            totalCount: 1,
            errorMessage: "Unable to start study session."
        ),
        startsOnAppear: false
    )
}

#Preview("Study - Completed Session") {
    StudyView(
        viewModel: .preview(currentCard: nil, reviewedCount: 3, totalCount: 3),
        startsOnAppear: false
    )
}

#Preview("Study - Waiting for Review") {
    StudyView(
        viewModel: .preview(
            currentCard: nil,
            reviewedCount: 1,
            totalCount: 1,
            scheduledCardCount: 1,
            nextReviewDate: Date.now.addingTimeInterval(300)
        ),
        startsOnAppear: false
    )
}
#endif
