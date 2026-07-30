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
                ContentUnavailableView("Detalhes indisponiveis", systemImage: "doc.text.magnifyingglass")
                    .accessibilityIdentifier("cardDetails.unavailable")
            }
        }
        .navigationTitle("Detalhes")
        .alert(
            "Erro",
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
            Text(viewModel.errorMessage ?? "")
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
                LabeledContent("Frente", value: details.front)
                    .accessibilityIdentifier("cardDetails.front")
                LabeledContent("Verso", value: details.back.isEmpty ? "Sem verso" : details.back)
                    .accessibilityIdentifier("cardDetails.back")
                LabeledContent("Baralho", value: details.deckName)
                LabeledContent("ID", value: details.id.uuidString)
                    .font(.caption)
                LabeledContent("Criado") {
                    Text(details.createdAt, format: .dateTime.day().month().year().hour().minute())
                }
                LabeledContent("Atualizado") {
                    Text(details.updatedAt, format: .dateTime.day().month().year().hour().minute())
                }
            }

            Section("Scheduling") {
                LabeledContent("Estado", value: details.scheduling.learningState.displayName)
                    .accessibilityIdentifier("cardDetails.scheduling.state")
                LabeledContent("Proxima revisao") {
                    Text(details.scheduling.dueDate, format: .dateTime.day().month().year().hour().minute())
                }
                LabeledContent("Tempo restante", value: intervalUntilText(details.scheduling.timeUntilDue))
                LabeledContent("Ultima revisao") {
                    if let lastReviewDate = details.scheduling.lastReviewDate {
                        Text(lastReviewDate, format: .dateTime.day().month().year().hour().minute())
                    } else {
                        Text("Nunca")
                    }
                }
                if let timeSinceLastReview = details.scheduling.timeSinceLastReview {
                    LabeledContent("Desde a ultima revisao", value: durationText(timeSinceLastReview))
                }
                LabeledContent("Estabilidade", value: formattedNumber(details.scheduling.stability))
                LabeledContent("Dificuldade", value: formattedNumber(details.scheduling.difficulty))
            }

            Section("Resumo") {
                LabeledContent("Total", value: "\(details.reviewSummary.totalCount)")
                LabeledContent("Again", value: "\(details.reviewSummary.againCount)")
                LabeledContent("Hard", value: "\(details.reviewSummary.hardCount)")
                LabeledContent("Good", value: "\(details.reviewSummary.goodCount)")
                LabeledContent("Easy", value: "\(details.reviewSummary.easyCount)")
            }

            Section("Review History") {
                if details.reviewHistory.isEmpty {
                    ContentUnavailableView("Sem revisoes", systemImage: "clock.badge.questionmark")
                        .accessibilityIdentifier("cardDetails.history.empty")
                } else {
                    ForEach(details.reviewHistory) { review in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(review.reviewedAt, format: .dateTime.day().month().year().hour().minute())
                                .font(.headline)
                            Text(review.rating.displayName)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)

                            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 6) {
                                GridRow {
                                    Text("Estado")
                                    Text("\(review.previousLearningState.displayName) -> \(review.resultingLearningState.displayName)")
                                }
                                GridRow {
                                    Text("Estabilidade")
                                    Text("\(formattedNumber(review.previousStability)) -> \(formattedNumber(review.resultingStability))")
                                }
                                GridRow {
                                    Text("Dificuldade")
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
            return "Atrasado ha \(durationText(abs(interval)))"
        }

        return "Em \(durationText(interval))"
    }

    private func durationText(_ interval: TimeInterval) -> String {
        let seconds = Int(interval.rounded())
        if seconds < 60 {
            return "\(seconds)s"
        }

        let minutes = seconds / 60
        if minutes < 60 {
            return "\(minutes)min"
        }

        let hours = minutes / 60
        if hours < 24 {
            return "\(hours)h"
        }

        let days = hours / 24
        return "\(days)d"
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
            viewModel: .preview(errorMessage: "Nao foi possivel carregar os detalhes do cartao."),
            loadsOnAppear: false
        )
    }
}

private extension LearningState {
    var displayName: String {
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
    var displayName: String {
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
