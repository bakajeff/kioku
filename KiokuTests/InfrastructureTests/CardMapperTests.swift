import Foundation
import Testing
@testable import Kioku

struct CardMapperTests {
    @Test func convertsRecordToDomain() {
        let card = CardMapper.toDomain(makeRecord())

        #expect(card.id == UUID(uuidString: "00000000-0000-0000-0000-000000000001")!)
        #expect(card.deckID == UUID(uuidString: "00000000-0000-0000-0000-000000000002")!)
        #expect(card.front == "Front")
        #expect(card.back == "Back")
        #expect(card.createdAt == Date(timeIntervalSince1970: 1_800))
        #expect(card.updatedAt == Date(timeIntervalSince1970: 3_600))
    }

    @Test func convertsDomainToRecord() {
        let card = Card(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000003")!,
            deckID: UUID(uuidString: "00000000-0000-0000-0000-000000000004")!,
            front: "Front",
            back: "Back",
            createdAt: Date(timeIntervalSince1970: 5_400),
            updatedAt: Date(timeIntervalSince1970: 7_200)
        )

        let record = CardMapper.toRecord(card)

        #expect(record.id == card.id)
        #expect(record.deckID == card.deckID)
        #expect(record.front == card.front)
        #expect(record.back == card.back)
        #expect(record.createdAt == card.createdAt)
        #expect(record.updatedAt == card.updatedAt)
    }

    private func makeRecord() -> CardRecord {
        CardRecord(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!,
            deckID: UUID(uuidString: "00000000-0000-0000-0000-000000000002")!,
            front: "Front",
            back: "Back",
            createdAt: Date(timeIntervalSince1970: 1_800),
            updatedAt: Date(timeIntervalSince1970: 3_600)
        )
    }
}
