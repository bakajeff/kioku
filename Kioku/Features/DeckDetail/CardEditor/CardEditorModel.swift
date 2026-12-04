import Observation
import SwiftUI

/// What the card editor is editing: both faces as the text editors hold them, and their selections.
@MainActor
@Observable
final class CardEditorModel {
    enum Face: Hashable, CaseIterable {
        case front
        case back

        /// The style of unformatted text, so the front reads like a question and the back like
        /// its answer.
        var textStyle: Font.TextStyle {
            switch self {
            case .front:
                .title3
            case .back:
                .body
            }
        }
    }

    var front: AttributedString
    var back: AttributedString
    var frontSelection = AttributedTextSelection()
    var backSelection = AttributedTextSelection()

    init(front: RichText, back: RichText) {
        self.front = AttributedString(editing: front, textStyle: Face.front.textStyle)
        self.back = AttributedString(editing: back, textStyle: Face.back.textStyle)
    }

    /// A card needs a front; its back may be empty.
    var canSave: Bool {
        !String(front.characters).allSatisfy(\.isWhitespace)
    }

    func isEmpty(_ face: Face) -> Bool {
        text(of: face).characters.isEmpty
    }

    /// The faces as card content, read with `fontContext` to tell formatted fonts apart.
    func content(fontContext: Font.Context) -> (front: RichText, back: RichText) {
        (
            RichText(editing: front, fontContext: fontContext),
            RichText(editing: back, fontContext: fontContext)
        )
    }

    private func text(of face: Face) -> AttributedString {
        switch face {
        case .front:
            front
        case .back:
            back
        }
    }
}
