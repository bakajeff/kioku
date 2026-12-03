import SwiftUI

/// A welcome screen in the style of the system "What's New" sheets.
struct OnboardingView: View {
    let continueAction: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 44) {
                Text("Welcome to Kioku")
                    .font(.largeTitle.bold())
                    .multilineTextAlignment(.center)
                    .padding(.top, 56)

                VStack(alignment: .leading, spacing: 28) {
                    OnboardingFeature(
                        systemImage: "rectangle.stack.fill",
                        tint: .blue,
                        title: "Organize with Decks",
                        description: "Keep related cards together, like vocabulary for a language or terms for a class."
                    )

                    OnboardingFeature(
                        systemImage: "calendar.badge.clock",
                        tint: .orange,
                        title: "Review at the Right Time",
                        description: "Kioku schedules each card just before you’re likely to forget it."
                    )

                    OnboardingFeature(
                        systemImage: "speaker.wave.2.fill",
                        tint: .pink,
                        title: "Hear Every Card",
                        description: "Listen to the front of a card in the deck’s language while you study."
                    )
                }
            }
            .frame(maxWidth: 480)
            .padding(.horizontal, 32)
            .frame(maxWidth: .infinity)
            .accessibilityIdentifier("onboarding.content")
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            Button(action: continueAction) {
                Text("Continue")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.glassProminent)
            .controlSize(.large)
            .frame(maxWidth: 480)
            .padding(.horizontal, 32)
            .padding(.bottom, 16)
            .accessibilityIdentifier("onboarding.continue")
        }
    }
}

private struct OnboardingFeature: View {
    let systemImage: String
    let tint: Color
    let title: LocalizedStringResource
    let description: LocalizedStringResource

    var body: some View {
        HStack(alignment: .center, spacing: 18) {
            Image(systemName: systemImage)
                .font(.title)
                .foregroundStyle(tint)
                .frame(width: 44)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)

                Text(description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    OnboardingView(continueAction: {})
}
