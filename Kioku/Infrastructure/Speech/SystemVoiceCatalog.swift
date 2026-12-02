@MainActor
final class SystemVoiceCatalog: VoiceCatalog {
    func hasNaturalVoice(for language: SpeechLanguage) -> Bool {
        VoiceSelector.hasNaturalVoice(for: language.rawValue)
    }
}
