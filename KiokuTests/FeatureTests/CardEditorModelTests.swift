import SwiftUI
import Testing
@testable import Kioku

@MainActor
struct CardEditorModelTests {
    private let fontContext = EnvironmentValues().fontResolutionContext

    @Test func readsBackEveryKindOfFormatting() {
        let front = RichText(runs: [
            .init("Run out of", formatting: TextFormatting(style: [.bold, .underline], color: .blue)),
            .init(" something", formatting: TextFormatting(style: .italic))
        ])
        let back = RichText(runs: [
            .init("Phrasal verb\n", formatting: TextFormatting(size: .heading)),
            .init("Ficar "),
            .init("sem", formatting: TextFormatting(style: [.bold, .italic, .strikethrough], size: .small, highlight: .yellow)),
            .init(" algo", formatting: TextFormatting(size: .title, color: .purple, highlight: .green))
        ])

        let content = CardEditorModel(front: front, back: back).content(fontContext: fontContext)

        #expect(content.front == front)
        #expect(content.back == back)
    }

    @Test func readsBackUnformattedText() {
        let content = CardEditorModel(front: "猫", back: .empty).content(fontContext: fontContext)

        #expect(content.front == "猫")
        #expect(content.back == .empty)
    }

    @Test func readsEmphasisAddedWithTheSystemCommands() {
        let model = CardEditorModel(front: "Cat", back: "Dog")
        model.front.font = Font.default.bold()
        model.back.font = Font.default.italic()

        let content = model.content(fontContext: fontContext)

        #expect(content.front.runs == [.init("Cat", formatting: TextFormatting(style: .bold))])
        #expect(content.back.runs == [.init("Dog", formatting: TextFormatting(style: .italic))])
    }

    @Test func leavesOutColorsOutsideThePalette() {
        let model = CardEditorModel(front: "Cat", back: .empty)
        model.front.foregroundColor = Color(red: 0.2, green: 0.4, blue: 0.6)
        model.front.backgroundColor = .pink

        #expect(model.content(fontContext: fontContext).front.isUnformatted)
    }

    @Test func savesOnlyWithAFront() {
        let model = CardEditorModel(front: .empty, back: "Answer")
        #expect(!model.canSave)

        model.front = " \n "
        #expect(!model.canSave)

        model.front = "Question"
        #expect(model.canSave)
    }

    @Test func tellsWhichFacesAreEmpty() {
        let model = CardEditorModel(front: "Question", back: .empty)

        #expect(!model.isEmpty(.front))
        #expect(model.isEmpty(.back))
    }

    @Test func drawsTheFrontLargerThanTheBack() {
        #expect(CardEditorModel.Face.front.textStyle == .title3)
        #expect(CardEditorModel.Face.back.textStyle == .body)
    }

    @Test func tracksChangesFromTheOpenedCard() {
        let model = CardEditorModel(front: "Cat", back: "Gato")
        #expect(!model.hasChanges)

        model.back = AttributedString("Gata")
        #expect(model.hasChanges)

        model.back = AttributedString("Gato")
        #expect(!model.hasChanges)
    }

    @Test func countsFormattingAsAChange() {
        let model = CardEditorModel(front: "Cat", back: .empty)
        model.frontSelection = AttributedTextSelection(range: model.front.startIndex..<model.front.endIndex)

        model.toggle(.bold, in: .front, fontContext: fontContext)

        #expect(model.hasChanges)
    }

    @Test func startsTheNextCardEmptyAndUnchanged() {
        let model = CardEditorModel(front: .empty, back: .empty)
        model.front = AttributedString("Cat")
        model.back = AttributedString("Gato")

        model.startNextCard()

        #expect(model.isEmpty(.front))
        #expect(model.isEmpty(.back))
        #expect(!model.hasChanges)
        #expect(model.addedCount == 1)

        model.startNextCard()
        #expect(model.addedCount == 2)
    }

    @Test func previewsTheCardAsItWillBeSaved() {
        let front = RichText(runs: [.init("  Cat ", formatting: TextFormatting(style: .bold))])
        let model = CardEditorModel(front: front, back: "Gato\n")

        let card = model.previewCard(fontContext: fontContext)

        #expect(card.front.runs == [.init("Cat", formatting: TextFormatting(style: .bold))])
        #expect(card.back == "Gato")
    }

    // MARK: - Formatting

    @Test func togglesAStyleOnTheSelection() {
        let model = CardEditorModel(front: "The cat", back: .empty)
        model.frontSelection = selection(of: "cat", in: model.front)

        model.toggle(.bold, in: .front, fontContext: fontContext)

        #expect(model.content(fontContext: fontContext).front.runs == [
            .init("The "),
            .init("cat", formatting: TextFormatting(style: .bold))
        ])
        #expect(model.formatting(of: .front, fontContext: fontContext).style == .bold)

        model.toggle(.bold, in: .front, fontContext: fontContext)

        #expect(model.content(fontContext: fontContext).front == "The cat")
    }

    @Test func addsAStyleWhenOnlyPartOfTheSelectionHasIt() {
        let front = RichText(runs: [.init("The ", formatting: TextFormatting(style: .bold)), .init("cat")])
        let model = CardEditorModel(front: front, back: .empty)
        model.frontSelection = AttributedTextSelection(range: model.front.startIndex..<model.front.endIndex)

        #expect(model.formatting(of: .front, fontContext: fontContext).style.isEmpty)

        model.toggle(.bold, in: .front, fontContext: fontContext)

        #expect(model.content(fontContext: fontContext).front.runs == [
            .init("The cat", formatting: TextFormatting(style: .bold))
        ])
    }

    @Test func setsSizeColorAndHighlightKeepingTheStyle() {
        let back = RichText(runs: [.init("Gato", formatting: TextFormatting(style: .italic))])
        let model = CardEditorModel(front: .empty, back: back)
        model.backSelection = AttributedTextSelection(range: model.back.startIndex..<model.back.endIndex)

        model.setSize(.heading, in: .back, fontContext: fontContext)
        model.setColor(.red, in: .back, fontContext: fontContext)
        model.setHighlight(.yellow, in: .back, fontContext: fontContext)

        let formatting = TextFormatting(style: .italic, size: .heading, color: .red, highlight: .yellow)
        #expect(model.content(fontContext: fontContext).back.runs == [.init("Gato", formatting: formatting)])
        #expect(model.formatting(of: .back, fontContext: fontContext) == SelectionFormatting(
            style: .italic,
            size: .heading,
            color: .red,
            highlight: .yellow
        ))
    }

    @Test func showsNoValueWhereTheSelectionDisagrees() {
        let front = RichText(runs: [
            .init("Big", formatting: TextFormatting(size: .title, color: .blue)),
            .init(" small", formatting: TextFormatting(size: .small, color: .blue))
        ])
        let model = CardEditorModel(front: front, back: .empty)
        model.frontSelection = AttributedTextSelection(range: model.front.startIndex..<model.front.endIndex)

        let formatting = model.formatting(of: .front, fontContext: fontContext)

        #expect(formatting.size == nil)
        #expect(formatting.color == .blue)
        #expect(formatting.highlight == nil)
    }

    @Test func clearsFormatting() {
        let front = RichText(runs: [
            .init("Cat", formatting: TextFormatting(style: [.bold, .underline], size: .title, color: .green, highlight: .purple))
        ])
        let model = CardEditorModel(front: front, back: .empty)
        model.frontSelection = AttributedTextSelection(range: model.front.startIndex..<model.front.endIndex)

        model.clearFormatting(in: .front, fontContext: fontContext)

        #expect(model.content(fontContext: fontContext).front == "Cat")
    }

    @Test func keepsYellowForHighlightsOnly() {
        #expect(!TextColor.textColors.contains(.yellow))
        #expect(TextColor.highlightColors.contains(.yellow))

        let model = CardEditorModel(front: "Cat", back: .empty)
        model.front.foregroundColor = TextColor.yellow.color

        #expect(model.content(fontContext: fontContext).front.isUnformatted)
    }

    private func selection(of word: String, in text: AttributedString) -> AttributedTextSelection {
        AttributedTextSelection(range: text.range(of: word)!)
    }
}
