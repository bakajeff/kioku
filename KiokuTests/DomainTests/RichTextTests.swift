import Foundation
import Testing
@testable import Kioku

struct RichTextTests {
    private let bold = TextFormatting(style: .bold)
    private let red = TextFormatting(color: .red)

    // MARK: - Normalization

    @Test func dropsEmptyRuns() {
        let text = RichText(runs: [.init(""), .init("Cat", formatting: bold), .init("", formatting: red)])

        #expect(text.runs == [.init("Cat", formatting: bold)])
    }

    @Test func mergesNeighborsWithTheSameFormatting() {
        let text = RichText(runs: [.init("Ca", formatting: bold), .init("t", formatting: bold), .init(" is")])

        #expect(text.runs == [.init("Cat", formatting: bold), .init(" is")])
    }

    @Test func keepsNeighborsWithDifferentFormattingApart() {
        let text = RichText(runs: [.init("Cat", formatting: bold), .init("Dog", formatting: red)])

        #expect(text.runs.count == 2)
    }

    @Test func sameLookingTextIsEqual() {
        let split = RichText(runs: [.init("Ca"), .init(""), .init("t")])

        #expect(split == RichText("Cat"))
    }

    @Test func plainInitializerMakesOneUnformattedRun() {
        #expect(RichText("猫").runs == [.init("猫", formatting: .plain)])
        #expect(RichText("").runs.isEmpty)
    }

    // MARK: - Plain text

    @Test func plainTextJoinsRuns() {
        let text = RichText(runs: [.init("The "), .init("cat", formatting: bold), .init(" sat", formatting: red)])

        #expect(text.plainText == "The cat sat")
    }

    @Test func blankWhenOnlyWhitespace() {
        #expect(RichText.empty.isBlank)
        #expect(RichText(runs: [.init(" \n", formatting: bold), .init("\t")]).isBlank)
        #expect(!RichText(" a ").isBlank)
    }

    @Test func unformattedWhenEveryRunIsPlain() {
        #expect(RichText.empty.isUnformatted)
        #expect(RichText("Cat").isUnformatted)
        #expect(!RichText(runs: [.init("Cat"), .init("!", formatting: bold)]).isUnformatted)
    }

    // MARK: - Trimming

    @Test func trimsWhitespaceAtBothEndsAndKeepsFormatting() {
        let text = RichText(runs: [.init("  The ", formatting: red), .init("cat", formatting: bold), .init(" \n")])

        #expect(text.trimmed().runs == [.init("The ", formatting: red), .init("cat", formatting: bold)])
    }

    @Test func trimmingRemovesWhitespaceOnlyRunsAtTheEnds() {
        let text = RichText(runs: [.init("\n", formatting: bold), .init(" 猫 "), .init("  ", formatting: red)])

        #expect(text.trimmed() == RichText("猫"))
    }

    @Test func trimmingBlankTextLeavesItEmpty() {
        #expect(RichText(runs: [.init(" ", formatting: bold), .init("\n")]).trimmed() == .empty)
    }

    @Test func trimmingKeepsInnerWhitespace() {
        #expect(RichText(" a \n b ").trimmed().plainText == "a \n b")
    }

    // MARK: - Coding

    @Test func roundTripsThroughJSON() throws {
        let formatting = TextFormatting(style: [.bold, .underline], size: .heading, color: .blue, highlight: .yellow)
        let text = RichText(runs: [.init("Cat ", formatting: formatting), .init("is "), .init("猫", formatting: red)])

        let data = try JSONEncoder().encode(text)

        #expect(try JSONDecoder().decode(RichText.self, from: data) == text)
    }

    @Test func leavesDefaultsOutOfTheJSON() throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys

        let json = String(decoding: try encoder.encode(RichText(runs: [.init("a"), .init("b", formatting: red)])), as: UTF8.self)

        #expect(json == #"[{"text":"a"},{"formatting":{"color":"red"},"text":"b"}]"#)
    }

    @Test func decodingFillsInMissingKeysWithDefaults() throws {
        let json = Data(#"[{"text":"a","formatting":{"size":"title"}},{"text":"b"}]"#.utf8)

        let text = try JSONDecoder().decode(RichText.self, from: json)

        #expect(text.runs == [.init("a", formatting: TextFormatting(size: .title)), .init("b")])
    }

    @Test func decodingNormalizesRuns() throws {
        let json = Data(#"[{"text":"Ca"},{"text":""},{"text":"t"}]"#.utf8)

        #expect(try JSONDecoder().decode(RichText.self, from: json) == RichText("Cat"))
    }
}
