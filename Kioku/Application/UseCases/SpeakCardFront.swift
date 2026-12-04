import Foundation

@MainActor
struct SpeakCardFront {
    private let deckRepository: any DeckRepository
    private let speechSynthesizer: any SpeechSynthesizer

    init(
        deckRepository: any DeckRepository,
        speechSynthesizer: any SpeechSynthesizer
    ) {
        self.deckRepository = deckRepository
        self.speechSynthesizer = speechSynthesizer
    }

    func callAsFunction(card: Card) async throws {
        guard let deck = try await deckRepository.deck(id: card.deckID) else {
            throw DomainError.deckNotFound
        }

        try speechSynthesizer.speak(card.front.plainText, language: deck.speechLanguage)
    }

    func stop() {
        speechSynthesizer.stop()
    }
}
