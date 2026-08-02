import AVFoundation
import Foundation

@MainActor
final class AppleSpeechSynthesizer: NSObject, SpeechSynthesizer {
    private let synthesizer: any SystemSpeechSynthesizing
    private let voiceProvider: (String) -> AVSpeechSynthesisVoice?

    init(
        synthesizer: any SystemSpeechSynthesizing = AVSpeechSynthesizer(),
        voiceProvider: @escaping (String) -> AVSpeechSynthesisVoice? = AVSpeechSynthesisVoice.init(language:)
    ) {
        self.synthesizer = synthesizer
        self.voiceProvider = voiceProvider
    }

    func speak(_ text: String, language: SpeechLanguage) throws {
        stop()

        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedText.isEmpty else {
            return
        }

        guard let voice = voiceProvider(language.rawValue) else {
            throw AppleSpeechSynthesizerError.voiceUnavailable
        }

        let utterance = AVSpeechUtterance(string: trimmedText)
        utterance.voice = voice
        synthesizer.speak(utterance)
    }

    func stop() {
        guard synthesizer.isSpeaking else {
            return
        }

        _ = synthesizer.stopSpeaking(at: .immediate)
    }
}

@MainActor
protocol SystemSpeechSynthesizing: AnyObject {
    var isSpeaking: Bool { get }

    func speak(_ utterance: AVSpeechUtterance)
    func stopSpeaking(at boundary: AVSpeechBoundary) -> Bool
}

extension AVSpeechSynthesizer: SystemSpeechSynthesizing {}

enum AppleSpeechSynthesizerError: Error {
    case voiceUnavailable
}
