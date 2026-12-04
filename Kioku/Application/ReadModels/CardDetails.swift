import Foundation

/// What the card details screen shows: the card, the name of its deck, and its review history.
nonisolated struct CardDetails: Equatable, Sendable {
    let card: Card
    let deckName: String
    /// Oldest first.
    let reviews: [Review]
}
