import Foundation

@MainActor
protocol SpeechSynthesizer: AnyObject {
    func speak(_ text: String, language: SpeechLanguage) throws
    func stop()
}
