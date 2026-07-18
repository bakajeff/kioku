import Foundation
@testable import Kioku

func makeDeck(idValue: Int, name: String, isArchived: Bool = false) -> Deck {
    Deck(
        id: UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", idValue))!,
        name: name,
        createdAt: Date(timeIntervalSince1970: 1_800),
        updatedAt: Date(timeIntervalSince1970: 1_800),
        isArchived: isArchived
    )
}

func makeCard(
    idValue: Int,
    deckID: UUID,
    front: String,
    back: String = "Back",
    createdAt: Date = Date(timeIntervalSince1970: 1_800),
    updatedAt: Date = Date(timeIntervalSince1970: 3_600),
    scheduling: SchedulingState? = nil
) -> Card {
    Card(
        id: UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", idValue))!,
        deckID: deckID,
        front: front,
        back: back,
        createdAt: createdAt,
        updatedAt: updatedAt,
        scheduling: scheduling
    )
}
