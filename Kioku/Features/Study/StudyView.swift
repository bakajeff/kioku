import SwiftUI

/// A full-screen study session: one card at a time, tap to reveal, then rate.
struct StudyView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State var viewModel: StudyViewModel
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
        .sensoryFeedback(.success, trigger: viewModel.state.isFinished) { wasFinished, isFinished in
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
        .task(id: viewModel.state.nextReviewDate) {
            guard viewModel.state.isWaiting else {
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
        } else if viewModel.state.isWaiting {
            waitingState
        } else if viewModel.state.isFinished {
            ContentUnavailableView {
                Label {
                    Text("Session Complete")
                } icon: {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                }
            } description: {
                Text(finishedSummaryText)
            } actions: {
                doneButton
            }
            .accessibilityIdentifier("study.finished")
        } else if let card = viewModel.state.currentCard {
            studyContent(card)
        }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        if !viewModel.state.isFinished && !viewModel.isEmpty {
            ToolbarItem(placement: .cancellationAction) {
                Button(role: .close) {
                    dismiss()
                }
                .accessibilityIdentifier("study.close")
            }
        }

        if viewModel.state.currentCard != nil {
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
            ProgressView(value: Double(viewModel.state.reviewedCount), total: Double(max(viewModel.state.totalCount, 1)))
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
            RatingButtons(
                intervals: viewModel.ratingIntervals,
                isReviewing: viewModel.isReviewing,
                answer: { rating in
                    await viewModel.answer(rating)
                }
            )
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

    // MARK: - States

    private var waitingState: some View {
        ContentUnavailableView {
            Label("Up Next Soon", systemImage: "clock")
        } description: {
            VStack(spacing: 8) {
                Text("Cards you just missed come back after a short break.")

                if let nextReviewDate = viewModel.state.nextReviewDate {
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
        guard viewModel.state.currentCard != nil else {
            return ""
        }

        return progressText
    }

    private var progressText: String {
        String(
            localized: "\(min(viewModel.state.reviewedCount + 1, viewModel.state.totalCount)) of \(viewModel.state.totalCount)",
            comment: "Position of the current card in the study session. Example: 2 of 10."
        )
    }

    private var finishedSummaryText: String {
        String(
            localized: "You reviewed \(viewModel.state.totalCount) cards.",
            comment: "Summary shown when a study session is completed."
        )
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
