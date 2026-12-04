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

            if formatting.size != .body || !formatting.style.isDisjoint(with: [.bold, .italic]) {
                var font = Font.system(textStyle)
                if formatting.size != .body {
                    font = font.scaled(by: formatting.size.scale)
                    part[CardTextSizeAttribute.self] = formatting.size
                }
                if formatting.style.contains(.bold) {
                    font = font.bold()
                }
                if formatting.style.contains(.italic) {
                    font = font.italic()
                }
                part.font = font
            }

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

extension RichText {
    /// Reads back what the editor holds. `fontContext` resolves fonts to tell bold and italic
    /// apart; colors outside the palette, and any other attribute, are left out.
    init(editing text: AttributedString, fontContext: Font.Context) {
        let runs = text.runs.map { run in
            var formatting = TextFormatting()

            if let font = run.font {
                let resolved = font.resolve(in: fontContext)
                if resolved.isBold {
                    formatting.style.insert(.bold)
                }
                if resolved.isItalic {
                    formatting.style.insert(.italic)
                }
            }
            if run.underlineStyle != nil {
                formatting.style.insert(.underline)
            }
            if run.strikethroughStyle != nil {
                formatting.style.insert(.strikethrough)
            }
            formatting.size = run[CardTextSizeAttribute.self] ?? .body
            formatting.color = run.foregroundColor.flatMap { color in
                TextColor.allCases.first { $0.color == color }
            }
            formatting.highlight = run.backgroundColor.flatMap { color in
                TextColor.allCases.first { $0.highlightColor == color }
            }

            return Run(String(text[run.range].characters), formatting: formatting)
        }

        self.init(runs: runs)
    }
}
