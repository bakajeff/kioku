import Foundation

nonisolated enum SpeechLanguage: String, CaseIterable, Sendable {
    case portugueseBrazil = "pt-BR"
    case englishUnitedStates = "en-US"
    case spanishSpain = "es-ES"
    case frenchFrance = "fr-FR"
    case germanGermany = "de-DE"
    case italianItaly = "it-IT"
    case japaneseJapan = "ja-JP"
    case koreanSouthKorea = "ko-KR"
    case chineseChina = "zh-CN"

    static let defaultLanguage = SpeechLanguage.portugueseBrazil
}
