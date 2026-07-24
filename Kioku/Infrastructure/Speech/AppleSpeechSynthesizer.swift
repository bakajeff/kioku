import AVFoundation
import Foundation

@MainActor
final class AppleSpeechSynthesizer: NSObject, SpeechSynthesizer {
    private let synthesizer: any SystemSpeechSynthesizing
    private let languageCode: String

    init(
        synthesizer: any SystemSpeechSynthesizing = AVSpeechSynthesizer(),
        languageCode: String = "pt-BR"
    ) {
        self.synthesizer = synthesizer
        self.languageCode = languageCode
    }

    func speak(_ text: String) {
        stop()

        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedText.isEmpty else {
            return
        }

        let utterance = AVSpeechUtterance(string: trimmedText)
        utterance.voice = AVSpeechSynthesisVoice(language: languageCode)
        synthesizer.speak(utterance)
    }

    func stop() {
        guard synthesizer.isSpeaking else {
            return
        }

        synthesizer.stopSpeaking(at: .immediate)
    }
}

@MainActor
protocol SystemSpeechSynthesizing: AnyObject {
    var isSpeaking: Bool { get }

    func speak(_ utterance: AVSpeechUtterance)
    func stopSpeaking(at boundary: AVSpeechBoundary) -> Bool
}

extension AVSpeechSynthesizer: SystemSpeechSynthesizing {}
