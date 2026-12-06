import SwiftUI

/// The card surface: the front, and once revealed, the back below a divider.
struct FlashcardView: View {
    let card: Card
    let isAnswerRevealed: Bool
    let reveal: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                FormattedText(card.front, rendering: RichTextRendering(textStyle: .title, weight: .semibold))
                    .accessibilityIdentifier("study.card.front")

                if isAnswerRevealed {
                    Divider()

                    Group {
                        if card.back == .empty {
                            Text("No answer")
                                .font(.title3)
                                .foregroundStyle(.secondary)
                        } else {
                            FormattedText(card.back, rendering: RichTextRendering(textStyle: .title3))
                        }
                    }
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
        .accessibilityActions {
            // Only while there is an answer left to show.
            if !isAnswerRevealed {
                Button("Show Answer", action: reveal)
            }
        }
    }
}

#if DEBUG
#Preview("Flashcard - Formatted") {
    FlashcardView(card: PreviewFixtures.formattedCard, isAnswerRevealed: true, reveal: {})
        .padding()
        .background(Color(uiColor: .systemGroupedBackground))
}

#Preview("Flashcard - Answer Revealed") {
    FlashcardView(card: PreviewFixtures.shortCard, isAnswerRevealed: true, reveal: {})
        .padding()
        .background(Color(uiColor: .systemGroupedBackground))
}
#endif
