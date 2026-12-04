import SwiftUI
import Testing
@testable import Kioku

struct RichTextRenderingTests {
    private let full = RichTextRendering(textStyle: .body)

    @Test func keepsTheCharacters() {
        let text = RichText(runs: [.init("The "), .init("cat", formatting: TextFormatting(style: .bold, size: .title))])

        #expect(String(AttributedString(text, rendering: full).characters) == "The cat")
    }

    @Test func leavesUnformattedTextToTheSurroundingFont() {
        let run = AttributedString(RichText("Cat"), rendering: full).runs.first!

        #expect(run.font == nil)
        #expect(run.inlinePresentationIntent == nil)
        #expect(run.foregroundColor == nil)
    }

    @Test func drawsEmphasisAsPresentationIntents() throws {
        let text = RichText(runs: [.init("Cat", formatting: TextFormatting(style: [.bold, .italic]))])

        let run = try #require(AttributedString(text, rendering: full).runs.first)

        #expect(run.inlinePresentationIntent == [.stronglyEmphasized, .emphasized])
        #expect(run.font == nil)
    }

    @Test func drawsLinesAndColors() throws {
        let formatting = TextFormatting(style: [.underline, .strikethrough], color: .red, highlight: .yellow)

        let run = try #require(AttributedString(RichText(runs: [.init("Cat", formatting: formatting)]), rendering: full).runs.first)

        #expect(run.underlineStyle == .single)
        #expect(run.strikethroughStyle == .single)
        #expect(run.foregroundColor == .red)
        #expect(run.backgroundColor == Color.yellow.opacity(0.3))
    }

    @Test func givesSizedTextItsOwnFont() throws {
        let text = RichText(runs: [.init("Cat", formatting: TextFormatting(size: .title))])

        let run = try #require(AttributedString(text, rendering: full).runs.first)

        #expect(run.font != nil)
    }

    @Test func compactRenderingLeavesOutSizesAndHighlights() throws {
        let formatting = TextFormatting(style: .bold, size: .title, color: .blue, highlight: .green)

        let run = try #require(AttributedString(RichText(runs: [.init("Cat", formatting: formatting)]), rendering: .compact(.body)).runs.first)

        #expect(run.font == nil)
        #expect(run.backgroundColor == nil)
        #expect(run.inlinePresentationIntent == .stronglyEmphasized)
        #expect(run.foregroundColor == .blue)
    }

    @Test func scalesSizesAroundTheSurroundingText() {
        let scales = TextSize.allCases.map(\.scale)

        #expect(scales == scales.sorted(by: >))
        #expect(TextSize.body.scale == 1)
    }
}
