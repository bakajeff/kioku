import Foundation

// Values pushed onto the navigation stack. Each carries only an ID, so the destination's view
// model is created when the screen is shown, and deck and card IDs can't be confused.

struct DeckRoute: Hashable {
    let deckID: UUID
}

struct CardRoute: Hashable {
    let cardID: UUID
}
