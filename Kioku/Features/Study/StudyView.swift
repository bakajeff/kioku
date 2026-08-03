import SwiftUI

struct StudyView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State var viewModel: StudyViewModel
    var startsOnAppear = true

    var body: some View {
        Group {
            if viewModel.isLoading {
                loadingState
            } else if viewModel.isEmpty {
                emptyState
            } else if viewModel.isWaiting {
                waitingState
            } else if viewModel.isFinished {
                finishedState
            } else if let card = viewModel.currentCard {
                studyContent(card)
            }
        }
        .navigationTitle("Study")
        .navigationBarTitleDisplayMode(.inline)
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

    private var loadingState: some View {
        ProgressView("Preparing study session")
            .controlSize(.regular)
            .accessibilityIdentifier("study.loading")
    }

    private var emptyState: some View {
        ContentUnavailableView(
            "All Caught Up",
            systemImage: "checkmark.circle",
            description: Text("There are no cards to study right now.")
        )
        .accessibilityIdentifier("study.empty")
    }

    private var finishedState: some View {
        ContentUnavailableView {
            Label("Session Completed", systemImage: "checkmark.circle.fill")
        } description: {
            Text(finishedSummaryText)
        }
        .accessibilityIdentifier("study.finished")
    }

    private var waitingState: some View {
        ContentUnavailableView {
            Label("Review Scheduled", systemImage: "clock.badge.checkmark")
        } description: {
            VStack(spacing: 8) {
                Text("The next card will appear automatically when it is due.")
                if let nextReviewDate = viewModel.nextReviewDate {
                    reviewCountdown(to: nextReviewDate)
                }
            }
        } actions: {
            Button("Finish for Now") {
                dismiss()
            }
            .buttonStyle(.borderedProminent)
        }
        .accessibilityIdentifier("study.waiting")
    }

    private func reviewCountdown(to date: Date) -> some View {
        TimelineView(.periodic(from: .now, by: 0.25)) { context in
            let remainingInterval = date.timeIntervalSince(context.date)

            if remainingInterval > 1 {
                Text(date, style: .relative)
                    .font(.headline)
                    .foregroundStyle(.primary)
            } else if remainingInterval > 0 {
                Text("Now")
                    .font(.headline)
                    .foregroundStyle(.primary)
            } else {
                HStack(spacing: 8) {
                    ProgressView()
                        .controlSize(.small)
                    Text("Preparing next card")
                }
                .font(.headline)
                .foregroundStyle(.primary)
            }
        }
    }

    private func studyContent(_ card: Card) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                progressHeader
                studyCard(card)
            }
            .frame(maxWidth: 720)
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 32)
            .frame(maxWidth: .infinity)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .safeAreaInset(edge: .bottom) {
            bottomControls
        }
    }

    private var progressHeader: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(progressTitle)
                    .font(.headline)
                    .foregroundStyle(.primary)

                Spacer(minLength: 12)

                Text(remainingText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            ProgressView(value: Double(viewModel.reviewedCount), total: Double(max(viewModel.totalCount, 1)))
                .accessibilityLabel("Study session progress")
                .accessibilityValue("\(viewModel.reviewedCount) of \(viewModel.totalCount)")
                .accessibilityIdentifier("study.progress")
        }
    }

    private func studyCard(_ card: Card) -> some View {
        VStack(alignment: .leading, spacing: 24) {
            frontSection(card)

            if viewModel.isAnswerRevealed {
                answerSection(card)
                    .transition(
                        reduceMotion
                            ? .opacity
                            : .opacity.combined(with: .move(edge: .top))
                    )
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Color(uiColor: .secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
        )
        .animation(reduceMotion ? nil : .snappy(duration: 0.22), value: viewModel.isAnswerRevealed)
    }

    private func frontSection(_ card: Card) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center, spacing: 12) {
                Text("Front")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)

                Spacer(minLength: 12)

            Button {
                Task {
                    await viewModel.speakCurrentCardFront()
                }
            } label: {
                    Image(systemName: "speaker.wave.2")
                        .frame(width: 44, height: 44)
                        .contentShape(.circle)
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.circle)
                .accessibilityLabel("Listen to card front")
                .accessibilityHint("Plays the front of the current card")
                .accessibilityIdentifier("study.speakFront")
            }

            Text(card.front)
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundStyle(.primary)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("study.card.front")
        }
    }

    private func answerSection(_ card: Card) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Divider()

            Text("Back")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)

            Text(card.back.isEmpty ? String(localized: "No back") : card.back)
                .font(.title3)
                .foregroundStyle(card.back.isEmpty ? .secondary : .primary)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("study.card.back")
        }
    }

    @ViewBuilder
    private var bottomControls: some View {
        VStack {
            if viewModel.isAnswerRevealed {
                ratingButtons
            } else {
                revealAnswerButton
            }
        }
        .frame(maxWidth: 560)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .background(.bar)
        .overlay(alignment: .top) {
            Divider()
        }
        .overlay {
            if viewModel.isReviewing {
                ProgressView()
                    .controlSize(.regular)
                    .padding(12)
                    .background(.regularMaterial, in: Circle())
            }
        }
    }

    private var revealAnswerButton: some View {
        Button {
            viewModel.revealAnswer()
        } label: {
            Label("Show Answer", systemImage: "eye")
                .frame(maxWidth: .infinity)
                .frame(minHeight: 44)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .accessibilityIdentifier("study.revealAnswer")
    }

    @ViewBuilder
    private var ratingButtons: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(spacing: 8) {
                ratingButton("Again", identifier: "again", systemImage: "arrow.counterclockwise", tint: .red, rating: .again)
                ratingButton("Hard", identifier: "hard", systemImage: "exclamationmark", tint: .orange, rating: .hard)
                ratingButton("Good", identifier: "good", systemImage: "checkmark", tint: .blue, rating: .good)
                ratingButton("Easy", identifier: "easy", systemImage: "sparkles", tint: .green, rating: .easy)
            }
            .disabled(viewModel.isReviewing)
            .accessibilityIdentifier("study.ratingButtons")
        } else {
            Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                GridRow {
                    ratingButton("Again", identifier: "again", systemImage: "arrow.counterclockwise", tint: .red, rating: .again)
                    ratingButton("Hard", identifier: "hard", systemImage: "exclamationmark", tint: .orange, rating: .hard)
                }
                GridRow {
                    ratingButton("Good", identifier: "good", systemImage: "checkmark", tint: .blue, rating: .good)
                    ratingButton("Easy", identifier: "easy", systemImage: "sparkles", tint: .green, rating: .easy)
                }
            }
            .disabled(viewModel.isReviewing)
            .accessibilityIdentifier("study.ratingButtons")
        }
    }

    private func ratingButton(
        _ title: LocalizedStringResource,
        identifier: String,
        systemImage: String,
        tint: Color,
        rating: ReviewRating
    ) -> some View {
        Button {
            Task {
                await viewModel.answer(rating)
            }
        } label: {
            VStack(spacing: 4) {
                Label(title, systemImage: systemImage)
                if let interval = viewModel.ratingIntervals[rating] {
                    Text(ratingIntervalText(interval))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
                .frame(maxWidth: .infinity)
                .frame(minHeight: 52)
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
        .tint(tint)
        .accessibilityValue(
            viewModel.ratingIntervals[rating].map(ratingIntervalText) ?? ""
        )
        .accessibilityIdentifier("study.rating.\(identifier)")
    }

    private func ratingIntervalText(_ interval: TimeInterval) -> String {
        guard interval > 0 else {
            return String(localized: "Now")
        }
        guard interval >= 60 else {
            return String(localized: "<1 min")
        }

        let formatter = DateComponentsFormatter()
        formatter.unitsStyle = .abbreviated
        formatter.maximumUnitCount = 1
        formatter.allowedUnits = if interval < 3_600 {
            [.minute]
        } else if interval < 86_400 {
            [.hour]
        } else {
            [.day]
        }

        return formatter.string(from: interval) ?? String(localized: "Now")
    }

    private var progressTitle: String {
        String(
            localized: "\(viewModel.reviewedCount) of \(viewModel.totalCount) studied",
            comment: "Study progress title. Example: 2 of 10 studied."
        )
    }

    private var remainingText: String {
        let remainingCount = max(viewModel.totalCount - viewModel.reviewedCount, 0)
        return String(localized: "\(remainingCount) remaining", comment: "Cards remaining in the study session.")
    }

    private var finishedSummaryText: String {
        let totalCount = viewModel.totalCount
        return String(
            localized: "\(totalCount) cards reviewed. Nice work.",
            comment: "Summary shown when a study session is completed."
        )
    }
}

#Preview("Study - Question Hidden") {
    NavigationStack {
        StudyView(
            viewModel: .preview(currentCard: PreviewFixtures.shortCard, totalCount: 3),
            startsOnAppear: false
        )
    }
}

#Preview("Study - Answer Revealed") {
    NavigationStack {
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
}

#Preview("Study - Long Content") {
    NavigationStack {
        StudyView(
            viewModel: .preview(
                currentCard: PreviewFixtures.longCard,
                totalCount: 2,
                isAnswerRevealed: true
            ),
            startsOnAppear: false
        )
    }
}

#Preview("Study - Loading") {
    NavigationStack {
        StudyView(
            viewModel: .preview(isLoading: true),
            startsOnAppear: false
        )
    }
}

#Preview("Study - Empty") {
    NavigationStack {
        StudyView(
            viewModel: .preview(currentCard: nil, totalCount: 0),
            startsOnAppear: false
        )
    }
}

#Preview("Study - Error") {
    NavigationStack {
        StudyView(
            viewModel: .preview(
                currentCard: PreviewFixtures.shortCard,
                totalCount: 1,
                errorMessage: "Unable to start study session."
            ),
            startsOnAppear: false
        )
    }
}

#Preview("Study - Completed Session") {
    NavigationStack {
        StudyView(
            viewModel: .preview(currentCard: nil, reviewedCount: 3, totalCount: 3),
            startsOnAppear: false
        )
    }
}

#Preview("Study - Waiting for Review") {
    NavigationStack {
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
}
