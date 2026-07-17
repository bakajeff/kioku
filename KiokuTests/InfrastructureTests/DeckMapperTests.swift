import Foundation
import Testing
@testable import Kioku

struct DeckMapperTests {
    @Test func convertsRecordToDomain() {
        let id = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
        let createdAt = Date(timeIntervalSince1970: 1_800)
        let updatedAt = Date(timeIntervalSince1970: 3_600)
        let record = DeckRecord(
            id: id,
            name: "Japanese",
            createdAt: createdAt,
            updatedAt: updatedAt,
            isArchived: true
        )

        let deck = DeckMapper.toDomain(record)

        #expect(deck == Deck(id: id, name: "Japanese", createdAt: createdAt, updatedAt: updatedAt, isArchived: true))
    }

    @Test func convertsDomainToRecord() {
        let deck = Deck(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000002")!,
            name: "Japanese",
            createdAt: Date(timeIntervalSince1970: 1_800),
            updatedAt: Date(timeIntervalSince1970: 3_600),
            isArchived: false
        )

        let record = DeckMapper.toRecord(deck)

        #expect(record.id == deck.id)
        #expect(record.name == deck.name)
        #expect(record.createdAt == deck.createdAt)
        #expect(record.updatedAt == deck.updatedAt)
        #expect(record.isArchived == deck.isArchived)
    }
}
