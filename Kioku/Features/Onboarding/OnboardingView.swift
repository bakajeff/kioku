import SwiftUI

struct OnboardingView: View {
    let continueAction: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                Text("Meet the Kioku App")
                    .font(.title2.bold())

                featureList
            }
            .frame(maxWidth: 560)
            .padding(.horizontal, 38)
            .padding(.top, 72)
            .padding(.bottom, 24)
            .frame(maxWidth: .infinity)
        }
        .background(Color(uiColor: .systemBackground))
        .safeAreaInset(edge: .bottom) {
            continueButton
        }
        .accessibilityIdentifier("onboarding.content")
    }

    private var featureList: some View {
        VStack(alignment: .leading, spacing: 22) {
            OnboardingFeature(
                systemImage: "rectangle.stack",
                title: "Organize with Decks",
                description: "Keep related cards together and choose a reading language for each deck."
            )

            OnboardingFeature(
                systemImage: "calendar.badge.clock",
                title: "Review at the Right Time",
                description: "Kioku schedules each card based on how well you remember it."
            )

            OnboardingFeature(
                systemImage: "speaker.wave.2",
                title: "Listen as You Learn",
                description: "Hear the front of a card during a review to reinforce pronunciation."
            )
        }
    }

    private var continueButton: some View {
        Button(action: continueAction) {
            Text("Continue")
                .font(.body.weight(.semibold))
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glassProminent)
        .tint(.accentColor)
        .controlSize(.large)
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 38)
        .padding(.top, 12)
        .padding(.bottom, 16)
        .accessibilityIdentifier("onboarding.continue")
    }
}

private struct OnboardingFeature: View {
    let systemImage: String
    let title: LocalizedStringResource
    let description: LocalizedStringResource

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: systemImage)
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(.tint)
                .frame(width: 46)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)

                Text(description)
                    .font(.body)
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
