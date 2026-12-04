import Testing
@testable import Kioku

struct ContentValidationTests {
    @Test func trimsDeckName() throws {
        #expect(try Deck.validatedName("  Japanese \n") == "Japanese")
    }

    @Test func rejectsBlankDeckName() {
        #expect(throws: DomainError.emptyDeckName) {
            try Deck.validatedName(" \n ")
        }
    }

    @Test func trimsCardFrontAndBack() throws {
        let content = try Card.validatedContent(front: " 猫 ", back: "\nCat ")

        #expect(content.front == "猫")
        #expect(content.back == "Cat")
    }

    @Test func keepsCardFormattingWhenTrimming() throws {
        let bold = TextFormatting(style: .bold)
        let front = RichText(runs: [.init(" The "), .init("cat", formatting: bold), .init(" \n")])

        let content = try Card.validatedContent(front: front, back: "")

        #expect(content.front.runs == [.init("The "), .init("cat", formatting: bold)])
    }

    @Test func rejectsCardFrontWithOnlyFormattedWhitespace() {
        #expect(throws: DomainError.emptyCardFront) {
            try Card.validatedContent(front: RichText(runs: [.init(" ", formatting: TextFormatting(style: .bold))]), back: "")
        }
    }

    @Test func allowsEmptyCardBack() throws {
        #expect(try Card.validatedContent(front: "猫", back: "  ").back == .empty)
    }

    @Test func rejectsBlankCardFront() {
        #expect(throws: DomainError.emptyCardFront) {
            try Card.validatedContent(front: "  ", back: "Cat")
        }
    }
}
