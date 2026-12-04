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
}
