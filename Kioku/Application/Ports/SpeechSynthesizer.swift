import Foundation

@MainActor
protocol SpeechSynthesizer: AnyObject {
    func speak(_ text: String) throws
    func stop()
}
