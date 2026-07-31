import SwiftUI

struct StudyView: View {
    @State var viewModel: StudyViewModel
    var startsOnAppear = true

    var body: some View {
        Group {
            if viewModel.isLoading {
                loadingState
            } else if viewModel.isEmpty {
                emptyState
            } else if viewModel.isFinished {
                finishedState
            } else if let card = viewModel.currentCard {
                studyContent(card)
            }
        }
        .navigationTitle("Study")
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
            guard startsOnAppear else {
                return
            }

            await viewModel.start()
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

    private func studyContent(_ card: Card) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                progressHeader

                VStack(alignment: .leading, spacing: 22) {
                    frontSection(card)

                    if viewModel.isAnswerRevealed {
                        answerSection(card)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }
                .padding(.horizontal, 2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .animation(.snappy(duration: 0.22), value: viewModel.isAnswerRevealed)
            }
            .padding(.horizontal)
            .padding(.top, 16)
            .padding(.bottom, 120)
        }
        .safeAreaInset(edge: .bottom) {
            bottomControls
        }
        .navigationBarTitleDisplayMode(.large)
    }

    private var progressHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(progressTitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Spacer(minLength: 12)

                Text(remainingText)
                    .font(.footnote)
                    .foregroundStyle(.tertiary)
            }

            ProgressView(value: Double(viewModel.reviewedCount), total: Double(max(viewModel.totalCount, 1)))
                .accessibilityLabel("Study session progress")
                .accessibilityValue("\(viewModel.reviewedCount) of \(viewModel.totalCount)")
                .accessibilityIdentifier("study.progress")
        }
    }

    private func frontSection(_ card: Card) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 12) {
                Text("Front")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)

                Spacer(minLength: 12)

                Button {
                    viewModel.speakCurrentCardFront()
                } label: {
                    Label("Listen to Front", systemImage: "speaker.wave.2")
                        .labelStyle(.iconOnly)
                }
                .buttonStyle(.glass)
                .controlSize(.small)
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
        VStack(alignment: .leading, spacing: 14) {
            Divider()
                .padding(.vertical, 2)

            Text("Back")
                .font(.caption)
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
        VStack(spacing: 12) {
            if viewModel.isReviewing {
                ProgressView()
                    .controlSize(.regular)
            }

            if viewModel.isAnswerRevealed {
                ratingButtons
            } else {
                revealAnswerButton
            }
        }
        .padding(.horizontal)
        .padding(.top, 10)
        .padding(.bottom, 10)
    }

    private var revealAnswerButton: some View {
        Button {
            viewModel.revealAnswer()
        } label: {
            Label("Show Answer", systemImage: "eye")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glassProminent)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .accessibilityIdentifier("study.revealAnswer")
    }

    private var ratingButtons: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                ratingButton("Again", identifier: "again", systemImage: "arrow.counterclockwise", rating: .again)
                ratingButton("Hard", identifier: "hard", systemImage: "exclamationmark", rating: .hard)
                ratingButton("Good", identifier: "good", systemImage: "checkmark", rating: .good)
                ratingButton("Easy", identifier: "easy", systemImage: "sparkles", rating: .easy)
            }

            Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                GridRow {
                    ratingButton("Again", identifier: "again", systemImage: "arrow.counterclockwise", rating: .again)
                    ratingButton("Hard", identifier: "hard", systemImage: "exclamationmark", rating: .hard)
                }
                GridRow {
                    ratingButton("Good", identifier: "good", systemImage: "checkmark", rating: .good)
                    ratingButton("Easy", identifier: "easy", systemImage: "sparkles", rating: .easy)
                }
            }
        }
        .disabled(viewModel.isReviewing)
        .accessibilityIdentifier("study.ratingButtons")
    }

    private func ratingButton(
        _ title: LocalizedStringResource,
        identifier: String,
        systemImage: String,
        rating: ReviewRating
    ) -> some View {
        Button {
            Task {
                await viewModel.answer(rating)
            }
        } label: {
            Label(title, systemImage: systemImage)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 38)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .accessibilityIdentifier("study.rating.\(identifier)")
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
