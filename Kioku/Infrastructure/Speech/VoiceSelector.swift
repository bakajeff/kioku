import AVFoundation

/// Picks the most natural-sounding installed voice for a language.
///
/// `AVSpeechSynthesisVoice(language:)` returns the compact default voice, which sounds robotic.
/// Enhanced and premium voices sound far more natural, but iOS only offers them once the person
/// downloads them in Settings › Accessibility › Read & Speak › Voices.
nonisolated enum VoiceSelector {
    struct Candidate: Equatable {
        let identifier: String
        let language: String
        let quality: AVSpeechSynthesisVoiceQuality
        /// Novelty voices (Bells, Bubbles…) and personal voices never make sense for flashcards.
        let isExcluded: Bool
    }

    static func preferredVoice(for language: String) -> AVSpeechSynthesisVoice? {
        let voices = AVSpeechSynthesisVoice.speechVoices()
        let candidates = voices.map { voice in
            Candidate(
                identifier: voice.identifier,
                language: voice.language,
                quality: voice.quality,
                isExcluded: voice.voiceTraits.contains(.isNoveltyVoice)
                    || voice.voiceTraits.contains(.isPersonalVoice)
            )
        }

        guard let identifier = preferredIdentifier(for: language, among: candidates) else {
            return AVSpeechSynthesisVoice(language: language)
        }

        return AVSpeechSynthesisVoice(identifier: identifier) ?? AVSpeechSynthesisVoice(language: language)
    }

    /// Prefers an exact locale match, then the highest quality, then a stable order by identifier.
    static func preferredIdentifier(for language: String, among candidates: [Candidate]) -> String? {
        candidates
            .filter { !$0.isExcluded && $0.language.caseInsensitiveCompare(language) == .orderedSame }
            .max { lhs, rhs in
                if lhs.quality.rank != rhs.quality.rank {
                    return lhs.quality.rank < rhs.quality.rank
                }
                return lhs.identifier > rhs.identifier
            }?
            .identifier
    }
}

private extension AVSpeechSynthesisVoiceQuality {
    nonisolated var rank: Int {
        switch self {
        case .premium:
            3
        case .enhanced:
            2
        case .default:
            1
        @unknown default:
            0
        }
    }
}
