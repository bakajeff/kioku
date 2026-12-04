import SwiftUI

/// The size of a run in the card editor. Fonts can't say which `TextSize` they were made from, so
/// the editor keeps it in this attribute and draws it with a scaled font.
enum CardTextSizeAttribute: CodableAttributedStringKey {
    typealias Value = TextSize
    static let name = "Kioku.CardTextSize"
}

/// The attributes the card editor keeps: SwiftUI's, and the size of each run.
struct CardTextAttributes: AttributeScope {
    let textSize: CardTextSizeAttribute
    let swiftUI: AttributeScopes.SwiftUIAttributes
}

/// What the card editor lets text keep, so pasted text and the system's formatting controls can't
/// add colors outside the palettes or line styles cards don't draw.
struct CardTextFormattingDefinition: AttributedTextFormattingDefinition {
    var body: some AttributedTextFormattingDefinition<CardTextAttributes> {
        ValueConstraint(
            for: \.swiftUI.foregroundColor,
            values: Set<Color?>([nil] + TextColor.textColors.map(\.color)),
            default: nil
        )
        ValueConstraint(
            for: \.swiftUI.backgroundColor,
            values: Set<Color?>([nil] + TextColor.highlightColors.map(\.highlightColor)),
            default: nil
        )
        ValueConstraint(for: \.swiftUI.underlineStyle, values: [nil, .single], default: .single)
        ValueConstraint(for: \.swiftUI.strikethroughStyle, values: [nil, .single], default: .single)
    }
}

extension Font {
    /// The font the editor gives a run, or `nil` for unformatted text, which then follows the
    /// editor's own font.
    static func cardEditing(textStyle: Font.TextStyle, size: TextSize, isBold: Bool, isItalic: Bool) -> Font? {
        guard size != .body || isBold || isItalic else {
            return nil
        }

        var font = Font.system(textStyle)
        if size != .body {
            font = font.scaled(by: size.scale)
        }
        if isBold {
            font = font.bold()
        }
        if isItalic {
            font = font.italic()
        }
        return font
    }
}

extension AttributedString {
    /// Card text as the editor shows it, where `textStyle` is the style of unformatted text.
    ///
    /// Unlike `init(_:rendering:)`, emphasis is drawn with fonts rather than presentation intents,
    /// because that is what the system's Bold and Italic commands change.
    init(editing text: RichText, textStyle: Font.TextStyle) {
        self.init()

        for run in text.runs {
            let formatting = run.formatting
            var part = AttributedString(run.text)

            if formatting.size != .body {
                part[CardTextSizeAttribute.self] = formatting.size
            }
            part.font = Font.cardEditing(
                textStyle: textStyle,
                size: formatting.size,
                isBold: formatting.style.contains(.bold),
                isItalic: formatting.style.contains(.italic)
            )

            if formatting.style.contains(.underline) {
                part.underlineStyle = .single
            }
            if formatting.style.contains(.strikethrough) {
                part.strikethroughStyle = .single
            }
            if let color = formatting.color {
                part.foregroundColor = color.color
            }
            if let highlight = formatting.highlight {
                part.backgroundColor = highlight.highlightColor
            }

            append(part)
        }
    }
}

extension TextFormatting {
    /// The formatting of one run of the editor's text. `fontContext` resolves fonts to tell bold
    /// and italic apart; colors outside the palettes, and any other attribute, are left out.
    init(editing attributes: AttributeContainer, fontContext: Font.Context) {
        self.init()

        if let font = attributes.font {
            let resolved = font.resolve(in: fontContext)
            if resolved.isBold {
                style.insert(.bold)
            }
            if resolved.isItalic {
                style.insert(.italic)
            }
        }
        if attributes.underlineStyle != nil {
            style.insert(.underline)
        }
        if attributes.strikethroughStyle != nil {
            style.insert(.strikethrough)
        }
        size = attributes[CardTextSizeAttribute.self] ?? .body
        color = attributes.foregroundColor.flatMap { color in
            TextColor.textColors.first { $0.color == color }
        }
        highlight = attributes.backgroundColor.flatMap { color in
            TextColor.highlightColors.first { $0.highlightColor == color }
        }
    }
}

extension RichText {
    /// Reads back what the editor holds.
    init(editing text: AttributedString, fontContext: Font.Context) {
        let runs = text.runs.map { run in
            Run(
                String(text[run.range].characters),
                formatting: TextFormatting(editing: run.attributes, fontContext: fontContext)
            )
        }

        self.init(runs: runs)
    }
}
