import SwiftUI

struct StudyView: View {
    @State var viewModel: StudyViewModel

    var body: some View {
        Group {
            if viewModel.isLoading {
                ProgressView()
                    .accessibilityIdentifier("study.loading")
            } else if viewModel.isEmpty {
                ContentUnavailableView("Nada para estudar", systemImage: "checkmark.circle")
                    .accessibilityIdentifier("study.empty")
            } else if viewModel.isFinished {
                ContentUnavailableView("Sessao concluida", systemImage: "checkmark.circle.fill")
                    .accessibilityIdentifier("study.finished")
            } else if let card = viewModel.currentCard {
                studyContent(card)
            }
        }
        .navigationTitle("Estudar")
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
            await viewModel.start()
        }
        .onDisappear {
            viewModel.stopSpeaking()
        }
    }

    private func studyContent(_ card: Card) -> some View {
        VStack(spacing: 24) {
            ProgressView(value: Double(viewModel.reviewedCount), total: Double(max(viewModel.totalCount, 1)))
                .accessibilityLabel("Progresso da sessao")
                .accessibilityValue("\(viewModel.reviewedCount) de \(viewModel.totalCount)")
                .accessibilityIdentifier("study.progress")

            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("Frente")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button {
                        viewModel.speakCurrentCardFront()
                    } label: {
                        Label("Ouvir frente", systemImage: "speaker.wave.2")
                            .labelStyle(.iconOnly)
                    }
                    .buttonStyle(.bordered)
                    .accessibilityLabel("Ouvir frente do cartao")
                    .accessibilityHint("Reproduz a frente do cartao atual")
                    .accessibilityIdentifier("study.speakFront")
                }
                Text(card.front)
                    .font(.title2)
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityIdentifier("study.card.front")

                if viewModel.isAnswerRevealed {
                    Divider()
                    Text("Verso")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(card.back.isEmpty ? "Sem verso" : card.back)
                        .font(.title3)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityIdentifier("study.card.back")
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.background)
            .overlay {
                RoundedRectangle(cornerRadius: 8)
                    .stroke(.quaternary)
            }

            if viewModel.isAnswerRevealed {
                ratingButtons
            } else {
                Button {
                    viewModel.revealAnswer()
                } label: {
                    Label("Revelar resposta", systemImage: "eye")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("study.revealAnswer")
            }
        }
        .padding()
    }

    private var ratingButtons: some View {
        Grid(horizontalSpacing: 12, verticalSpacing: 12) {
            GridRow {
                ratingButton("Again", systemImage: "arrow.counterclockwise", rating: .again)
                ratingButton("Hard", systemImage: "exclamationmark", rating: .hard)
            }
            GridRow {
                ratingButton("Good", systemImage: "checkmark", rating: .good)
                ratingButton("Easy", systemImage: "sparkles", rating: .easy)
            }
        }
        .disabled(viewModel.isReviewing)
        .accessibilityIdentifier("study.ratingButtons")
    }

    private func ratingButton(_ title: String, systemImage: String, rating: ReviewRating) -> some View {
        Button {
            Task {
                await viewModel.answer(rating)
            }
        } label: {
            Label(title, systemImage: systemImage)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .accessibilityIdentifier("study.rating.\(title.lowercased())")
    }
}
