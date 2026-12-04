import Foundation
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
    /// How many cards were saved with "Save and Add Another" since the editor opened.
    private(set) var addedCount = 0
    private var savedFront: AttributedString
    private var savedBack: AttributedString

    init(front: RichText, back: RichText) {
        let front = AttributedString(editing: front, textStyle: Face.front.textStyle)
        let back = AttributedString(editing: back, textStyle: Face.back.textStyle)
        self.front = front
        self.back = back
        savedFront = front
        savedBack = back
    }

    /// Whether closing the editor would lose anything typed or formatted.
    var hasChanges: Bool {
        front != savedFront || back != savedBack
    }

    /// Empties both faces for the next card, after one was saved.
    func startNextCard() {
        front = AttributedString()
        back = AttributedString()
        frontSelection = AttributedTextSelection()
        backSelection = AttributedTextSelection()
        savedFront = front
        savedBack = back
        addedCount += 1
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

    /// The card as it will be studied, for the preview.
    func previewCard(fontContext: Font.Context) -> Card {
        let content = content(fontContext: fontContext)
        return Card(
            id: UUID(),
            deckID: UUID(),
            front: content.front.trimmed(),
            back: content.back.trimmed(),
            createdAt: .now,
            updatedAt: .now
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

// MARK: - Formatting

/// What the formatting controls show for a selection: a value is set only when the whole
/// selection has it, or, at an insertion point, when the next typed text will.
struct SelectionFormatting: Equatable {
    var style: TextStyle = []
    var size: TextSize?
    var color: TextColor?
    var highlight: TextColor?
}

extension CardEditorModel {
    func formatting(of face: Face, fontContext: Font.Context) -> SelectionFormatting {
        let text = text(of: face)
        let formattings = selection(of: face).attributes(in: text).map { attributes in
            TextFormatting(editing: attributes, fontContext: fontContext)
        }
        guard let first = formattings.first else {
            return SelectionFormatting(size: .body)
        }

        return SelectionFormatting(
            style: formattings.reduce(first.style) { $0.intersection($1.style) },
            size: formattings.allSatisfy { $0.size == first.size } ? first.size : nil,
            color: formattings.allSatisfy { $0.color == first.color } ? first.color : nil,
            highlight: formattings.allSatisfy { $0.highlight == first.highlight } ? first.highlight : nil
        )
    }

    /// Adds `style` to the selection, or removes it when the whole selection already has it.
    func toggle(_ style: TextStyle, in face: Face, fontContext: Font.Context) {
        let isOn = formatting(of: face, fontContext: fontContext).style.isSuperset(of: style)
        transform(face, fontContext: fontContext) { formatting in
            if isOn {
                formatting.style.subtract(style)
            } else {
                formatting.style.formUnion(style)
            }
        }
    }

    func setSize(_ size: TextSize, in face: Face, fontContext: Font.Context) {
        transform(face, fontContext: fontContext) { $0.size = size }
    }

    func setColor(_ color: TextColor?, in face: Face, fontContext: Font.Context) {
        transform(face, fontContext: fontContext) { $0.color = color }
    }

    func setHighlight(_ highlight: TextColor?, in face: Face, fontContext: Font.Context) {
        transform(face, fontContext: fontContext) { $0.highlight = highlight }
    }

    func clearFormatting(in face: Face, fontContext: Font.Context) {
        transform(face, fontContext: fontContext) { $0 = .plain }
    }

    /// Changes the formatting of every run in the selection, or of the text typed next at an
    /// insertion point, keeping the rest of each run's formatting.
    private func transform(_ face: Face, fontContext: Font.Context, _ change: (inout TextFormatting) -> Void) {
        switch face {
        case .front:
            Self.transform(&front, selection: &frontSelection, textStyle: face.textStyle, fontContext: fontContext, change)
        case .back:
            Self.transform(&back, selection: &backSelection, textStyle: face.textStyle, fontContext: fontContext, change)
        }
    }

    private static func transform(
        _ text: inout AttributedString,
        selection: inout AttributedTextSelection,
        textStyle: Font.TextStyle,
        fontContext: Font.Context,
        _ change: (inout TextFormatting) -> Void
    ) {
        text.transformAttributes(in: &selection) { attributes in
            var formatting = TextFormatting(editing: attributes, fontContext: fontContext)
            change(&formatting)

            attributes.font = Font.cardEditing(
                textStyle: textStyle,
                size: formatting.size,
                isBold: formatting.style.contains(.bold),
                isItalic: formatting.style.contains(.italic)
            )
            attributes[CardTextSizeAttribute.self] = formatting.size == .body ? nil : formatting.size
            attributes.underlineStyle = formatting.style.contains(.underline) ? .single : nil
            attributes.strikethroughStyle = formatting.style.contains(.strikethrough) ? .single : nil
            attributes.foregroundColor = formatting.color?.color
            attributes.backgroundColor = formatting.highlight?.highlightColor
        }
    }

    private func selection(of face: Face) -> AttributedTextSelection {
        switch face {
        case .front:
            frontSelection
        case .back:
            backSelection
        }
    }
}
