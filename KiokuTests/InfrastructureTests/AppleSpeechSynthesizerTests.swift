import AVFoundation
import Testing
@testable import Kioku

@MainActor
struct AppleSpeechSynthesizerTests {
    @Test func requestsSpeech() throws {
        let systemSynthesizer = SpySystemSpeechSynthesizer()
        let speechSynthesizer = AppleSpeechSynthesizer(
            synthesizer: systemSynthesizer,
            languageCode: "pt-BR"
        )

        try speechSynthesizer.speak("Frente do cartao")

        #expect(systemSynthesizer.spokenTexts == ["Frente do cartao"])
        #expect(systemSynthesizer.stopCallCount == 0)
    }

    @Test func stopsSpeech() {
        let systemSynthesizer = SpySystemSpeechSynthesizer(isSpeaking: true)
        let speechSynthesizer = AppleSpeechSynthesizer(synthesizer: systemSynthesizer)

        speechSynthesizer.stop()

        #expect(systemSynthesizer.stopCallCount == 1)
        #expect(systemSynthesizer.stopBoundaries == [.immediate])
    }

    @Test func replacesPreviousSpeech() throws {
        let systemSynthesizer = SpySystemSpeechSynthesizer(isSpeaking: true)
        let speechSynthesizer = AppleSpeechSynthesizer(synthesizer: systemSynthesizer)

        try speechSynthesizer.speak("Nova frente")

        #expect(systemSynthesizer.stopCallCount == 1)
        #expect(systemSynthesizer.spokenTexts == ["Nova frente"])
    }

    @Test func ignoresEmptyTextAfterStoppingCurrentSpeech() throws {
        let systemSynthesizer = SpySystemSpeechSynthesizer(isSpeaking: true)
        let speechSynthesizer = AppleSpeechSynthesizer(synthesizer: systemSynthesizer)

        try speechSynthesizer.speak("   \n  ")

        #expect(systemSynthesizer.stopCallCount == 1)
        #expect(systemSynthesizer.spokenTexts.isEmpty)
    }

    @Test func usesConfiguredLanguage() throws {
        let systemSynthesizer = SpySystemSpeechSynthesizer()
        let speechSynthesizer = AppleSpeechSynthesizer(
            synthesizer: systemSynthesizer,
            languageCode: "en-US"
        )

        try speechSynthesizer.speak("Front")

        #expect(systemSynthesizer.spokenUtterances.first?.voice?.language == "en-US")
    }
}

@MainActor
private final class SpySystemSpeechSynthesizer: SystemSpeechSynthesizing {
    var isSpeaking: Bool
    private(set) var spokenUtterances: [AVSpeechUtterance] = []
    private(set) var stopBoundaries: [AVSpeechBoundary] = []

    init(isSpeaking: Bool = false) {
        self.isSpeaking = isSpeaking
    }

    var spokenTexts: [String] {
        spokenUtterances.map(\.speechString)
    }

    var stopCallCount: Int {
        stopBoundaries.count
    }

    func speak(_ utterance: AVSpeechUtterance) {
        spokenUtterances.append(utterance)
        isSpeaking = true
    }

    func stopSpeaking(at boundary: AVSpeechBoundary) -> Bool {
        stopBoundaries.append(boundary)
        isSpeaking = false
        return true
    }
}
