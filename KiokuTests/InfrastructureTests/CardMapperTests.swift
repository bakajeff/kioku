import Foundation
import Testing
@testable import Kioku

struct CardMapperTests {
    @Test func convertsRecordToDomain() throws {
        let card = try CardMapper.toDomain(makeRecord())

        #expect(card.id == UUID(uuidString: "00000000-0000-0000-0000-000000000001")!)
        #expect(card.deckID == UUID(uuidString: "00000000-0000-0000-0000-000000000002")!)
        #expect(card.front == "Front")
        #expect(card.back == "Back")
        #expect(card.createdAt == Date(timeIntervalSince1970: 1_800))
        #expect(card.updatedAt == Date(timeIntervalSince1970: 3_600))
        #expect(card.scheduling.dueDate == Date(timeIntervalSince1970: 5_400))
        #expect(card.scheduling.lastReviewDate == Date(timeIntervalSince1970: 4_500))
        #expect(card.scheduling.stability == 2.5)
        #expect(card.scheduling.difficulty == 3.5)
        #expect(card.scheduling.learningState == .review)
        #expect(card.scheduling.learningStep == 2)
        #expect(card.scheduling.reviewCount == 8)
        #expect(card.scheduling.lapseCount == 3)
    }

    @Test func convertsDomainToRecord() {
        let card = Card(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000003")!,
            deckID: UUID(uuidString: "00000000-0000-0000-0000-000000000004")!,
            front: "Front",
            back: "Back",
            createdAt: Date(timeIntervalSince1970: 5_400),
            updatedAt: Date(timeIntervalSince1970: 7_200),
            scheduling: SchedulingState(
                dueDate: Date(timeIntervalSince1970: 9_000),
                lastReviewDate: Date(timeIntervalSince1970: 8_000),
                stability: 4.5,
                difficulty: 5.5,
                learningState: .relearning,
                learningStep: 1,
                reviewCount: 12,
                lapseCount: 4
            )
        )

        let record = CardMapper.toRecord(card)

        #expect(record.id == card.id)
        #expect(record.deckID == card.deckID)
        #expect(record.front == card.front.plainText)
        #expect(record.back == card.back.plainText)
        #expect(record.createdAt == card.createdAt)
        #expect(record.updatedAt == card.updatedAt)
        #expect(record.dueDate == card.scheduling.dueDate)
        #expect(record.lastReviewDate == card.scheduling.lastReviewDate)
        #expect(record.stability == card.scheduling.stability)
        #expect(record.difficulty == card.scheduling.difficulty)
        #expect(record.learningStateRawValue == card.scheduling.learningState.rawValue)
        #expect(record.learningStep == card.scheduling.learningStep)
        #expect(record.reviewCount == card.scheduling.reviewCount)
        #expect(record.lapseCount == card.scheduling.lapseCount)
    }

    @Test func storesFormattingNextToThePlainText() throws {
        let front = RichText(runs: [.init("The "), .init("cat", formatting: TextFormatting(style: .bold, color: .red))])
        let back = RichText(runs: [.init("猫", formatting: TextFormatting(size: .title, highlight: .yellow))])
        let card = makeCard(idValue: 1, deckID: UUID(), front: front, back: back)

        let record = CardMapper.toRecord(card)

        #expect(record.front == "The cat")
        #expect(record.back == "猫")
        #expect(record.frontRuns != nil)
        #expect(record.backRuns != nil)
        let roundTripped = try CardMapper.toDomain(record)
        #expect(roundTripped.front == front)
        #expect(roundTripped.back == back)
    }

    @Test func storesNoRunsForUnformattedText() {
        let record = CardMapper.toRecord(makeCard(idValue: 1, deckID: UUID(), front: "Front", back: "Back"))

        #expect(record.frontRuns == nil)
        #expect(record.backRuns == nil)
    }

    @Test func clearsRunsWhenFormattingIsRemoved() {
        let record = CardMapper.toRecord(
            makeCard(idValue: 1, deckID: UUID(), front: RichText(runs: [.init("Front", formatting: TextFormatting(style: .italic))]))
        )

        CardMapper.update(record, with: makeCard(idValue: 1, deckID: UUID(), front: "Front"))

        #expect(record.frontRuns == nil)
    }

    @Test func readsThePlainTextWhenRunsDoNotDecode() throws {
        let record = makeRecord()
        record.frontRuns = Data("not json".utf8)

        #expect(try CardMapper.toDomain(record).front == "Front")
    }

    @Test func rejectsInvalidLearningStateRawValue() {
        let record = makeRecord(learningStateRawValue: 999)

        #expect(throws: PersistenceMappingError.invalidLearningStateRawValue(999)) {
            try CardMapper.toDomain(record)
        }
    }

    private func makeRecord(
        learningStateRawValue: Int = LearningState.review.rawValue
    ) -> CardRecord {
        CardRecord(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!,
            deckID: UUID(uuidString: "00000000-0000-0000-0000-000000000002")!,
            front: "Front",
            back: "Back",
            createdAt: Date(timeIntervalSince1970: 1_800),
            updatedAt: Date(timeIntervalSince1970: 3_600),
            dueDate: Date(timeIntervalSince1970: 5_400),
            lastReviewDate: Date(timeIntervalSince1970: 4_500),
            stability: 2.5,
            difficulty: 3.5,
            learningStateRawValue: learningStateRawValue,
            learningStep: 2,
            reviewCount: 8,
            lapseCount: 3
        )
    }
}
