import AVFoundation
import Testing
@testable import Kioku

struct VoiceSelectorTests {
    @Test func prefersPremiumOverEnhancedAndDefault() {
        let candidates = [
            candidate("compact", quality: .default),
            candidate("premium", quality: .premium),
            candidate("enhanced", quality: .enhanced),
        ]

        #expect(VoiceSelector.preferredIdentifier(for: "en-US", among: candidates) == "premium")
    }

    @Test func ignoresVoicesForOtherLocales() {
        let candidates = [
            candidate("british-premium", language: "en-GB", quality: .premium),
            candidate("american-default", language: "en-US", quality: .default),
        ]

        #expect(VoiceSelector.preferredIdentifier(for: "en-US", among: candidates) == "american-default")
    }

    @Test func skipsNoveltyAndPersonalVoices() {
        let candidates = [
            candidate("bells", quality: .premium, isExcluded: true),
            candidate("enhanced", quality: .enhanced),
        ]

        #expect(VoiceSelector.preferredIdentifier(for: "en-US", among: candidates) == "enhanced")
    }

    @Test func breaksTiesByIdentifier() {
        let candidates = [
            candidate("b", quality: .enhanced),
            candidate("a", quality: .enhanced),
        ]

        #expect(VoiceSelector.preferredIdentifier(for: "en-US", among: candidates) == "a")
    }

    @Test func returnsNilWhenNoVoiceMatches() {
        let candidates = [candidate("japanese", language: "ja-JP", quality: .premium)]

        #expect(VoiceSelector.preferredIdentifier(for: "pt-BR", among: candidates) == nil)
    }

    @Test func reportsNaturalVoiceWhenEnhancedOrPremiumIsInstalled() {
        let candidates = [
            candidate("compact", quality: .default),
            candidate("enhanced", quality: .enhanced),
        ]

        #expect(VoiceSelector.hasNaturalVoice(for: "en-US", among: candidates))
    }

    @Test func reportsNoNaturalVoiceWhenOnlyTheBasicVoiceIsInstalled() {
        let candidates = [
            candidate("compact", quality: .default),
            candidate("bells", quality: .premium, isExcluded: true),
            candidate("british", language: "en-GB", quality: .premium),
        ]

        #expect(!VoiceSelector.hasNaturalVoice(for: "en-US", among: candidates))
    }

    private func candidate(
        _ identifier: String,
        language: String = "en-US",
        quality: AVSpeechSynthesisVoiceQuality,
        isExcluded: Bool = false
    ) -> VoiceSelector.Candidate {
        VoiceSelector.Candidate(
            identifier: identifier,
            language: language,
            quality: quality,
            isExcluded: isExcluded
        )
    }
}
