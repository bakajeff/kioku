import SwiftUI

struct StudyView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State var viewModel: StudyViewModel
    @State private var pendingRating: ReviewRating? = nil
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
        .navigationTitle("Review")
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.impact(flexibility: .soft), trigger: viewModel.isAnswerRevealed) { wasRevealed, isRevealed in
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
        } actions: {
            Button("Done") {
                dismiss()
            }
            .buttonStyle(.borderedProminent)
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
            .buttonStyle(.bordered)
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
            Text(progressTitle)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)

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
                    .transition(.opacity)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Color(uiColor: .secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 24, style: .continuous)
        )
        .animation(reduceMotion ? nil : .snappy(duration: 0.22), value: viewModel.isAnswerRevealed)
    }

    private func frontSection(_ card: Card) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center, spacing: 12) {
                Text("Question")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)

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
                .buttonStyle(.glass)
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

            Text("Answer")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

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
        GlassEffectContainer(spacing: 12) {
            VStack {
                if viewModel.isAnswerRevealed {
                    ratingButtons
                } else {
                    revealAnswerButton
                }
            }
            .padding(8)
            .glassEffect(.regular, in: .rect(cornerRadius: 30))
        }
        .frame(maxWidth: 560)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .animation(reduceMotion ? nil : .snappy(duration: 0.22), value: viewModel.isAnswerRevealed)
    }

    private var revealAnswerButton: some View {
        Button {
            viewModel.revealAnswer()
        } label: {
            Text("Show Answer")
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
                ratingButton("Again", identifier: "again", tint: .red, rating: .again)
                ratingButton("Hard", identifier: "hard", rating: .hard)
                ratingButton("Good", identifier: "good", rating: .good)
                ratingButton("Easy", identifier: "easy", rating: .easy)
            }
            .disabled(viewModel.isReviewing)
            .accessibilityIdentifier("study.ratingButtons")
        } else {
            Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                GridRow {
                    ratingButton("Again", identifier: "again", tint: .red, rating: .again)
                    ratingButton("Hard", identifier: "hard", rating: .hard)
                }
                GridRow {
                    ratingButton("Good", identifier: "good", rating: .good)
                    ratingButton("Easy", identifier: "easy", rating: .easy)
                }
            }
            .disabled(viewModel.isReviewing)
            .accessibilityIdentifier("study.ratingButtons")
        }
    }

    private func ratingButton(
        _ title: LocalizedStringResource,
        identifier: String,
        tint: Color = .primary,
        rating: ReviewRating
    ) -> some View {
        Button {
            Task {
                pendingRating = rating
                defer { pendingRating = nil }
                await viewModel.answer(rating)
            }
        } label: {
            VStack(spacing: 4) {
                Text(title)
                    .fontWeight(.medium)
                if let interval = viewModel.ratingIntervals[rating] {
                    Text(ratingIntervalText(interval))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
                .frame(maxWidth: .infinity)
                .frame(minHeight: 52)
                .opacity(pendingRating == rating ? 0 : 1)
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
        .tint(tint)
        .overlay {
            if pendingRating == rating {
                ProgressView()
                    .controlSize(.small)
            }
        }
        .opacity(viewModel.isReviewing && pendingRating != rating ? 0.55 : 1)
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
            localized: "\(viewModel.reviewedCount) of \(viewModel.totalCount)",
            comment: "Study progress title. Example: 2 of 10."
        )
    }

    private var finishedSummaryText: String {
        let totalCount = viewModel.totalCount
        return String(
            localized: "\(totalCount) cards reviewed. Nice work.",
            comment: "Summary shown when a study session is completed."
        )
    }
}

#if DEBUG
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
#endif
