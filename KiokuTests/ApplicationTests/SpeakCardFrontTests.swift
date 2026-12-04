import Foundation
import Testing
@testable import Kioku

@MainActor
struct SpeakCardFrontTests {
    @Test func speaksFrontUsingCardsDeckLanguage() async throws {
        let deck = makeDeck(
            idValue: 1,
            name: "Japanese",
            speechLanguage: .japaneseJapan
        )
        let card = makeCard(idValue: 1, deckID: deck.id, front: "こんにちは")
        let speechSynthesizer = SpeakCardFrontSpySynthesizer()
        let speakCardFront = SpeakCardFront(
            deckRepository: InMemoryDeckRepository(decks: [deck]),
            speechSynthesizer: speechSynthesizer
        )

        try await speakCardFront(card: card)

        #expect(speechSynthesizer.spokenText == card.front.plainText)
        #expect(speechSynthesizer.spokenLanguage == .japaneseJapan)
    }

    @Test func rejectsCardWithoutDeck() async throws {
        let speakCardFront = SpeakCardFront(
            deckRepository: InMemoryDeckRepository(),
            speechSynthesizer: SpeakCardFrontSpySynthesizer()
        )
        let card = makeCard(idValue: 1, deckID: UUID(), front: "Front")

        await #expect(throws: DomainError.deckNotFound) {
            try await speakCardFront(card: card)
        }
    }

    @Test func stopDelegatesToSynthesizer() {
        let speechSynthesizer = SpeakCardFrontSpySynthesizer()
        let speakCardFront = SpeakCardFront(
            deckRepository: InMemoryDeckRepository(),
            speechSynthesizer: speechSynthesizer
        )

        speakCardFront.stop()

        #expect(speechSynthesizer.didStop)
    }
}

@MainActor
private final class SpeakCardFrontSpySynthesizer: SpeechSynthesizer {
    private(set) var spokenText: String?
    private(set) var spokenLanguage: SpeechLanguage?
    private(set) var didStop = false

    func speak(_ text: String, language: SpeechLanguage) {
        spokenText = text
        spokenLanguage = language
    }

    func stop() {
        didStop = true
    }
}
