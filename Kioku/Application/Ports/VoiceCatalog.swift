@MainActor
protocol VoiceCatalog: AnyObject {
    /// Whether the device has a voice for this language that sounds natural,
    /// rather than only the basic voice that ships with the system.
    func hasNaturalVoice(for language: SpeechLanguage) -> Bool
}
