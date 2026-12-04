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

    @Test func allowsEmptyCardBack() throws {
        #expect(try Card.validatedContent(front: "猫", back: "  ").back.isEmpty)
    }

    @Test func rejectsBlankCardFront() {
        #expect(throws: DomainError.emptyCardFront) {
            try Card.validatedContent(front: "  ", back: "Cat")
        }
    }
}
