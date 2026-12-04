import SwiftUI
import UIKit

/// How card text is drawn in one place of the interface: the text style and weight of its
/// unformatted text, and which formatting that place has room for.
struct RichTextRendering: Equatable {
    var textStyle: Font.TextStyle
    var weight: Font.Weight = .regular
    /// Whether titles and other sizes are drawn larger or smaller than the surrounding text.
    var showsSizes = true
    var showsHighlights = true

    /// For a single line in a list: emphasis and colors only, so rows keep an even height.
    static func compact(_ textStyle: Font.TextStyle) -> RichTextRendering {
        RichTextRendering(textStyle: textStyle, showsSizes: false, showsHighlights: false)
    }
}

extension TextColor {
    /// The colors offered for text. Yellow text is hard to read on light backgrounds, so yellow is
    /// only offered as a highlight.
    static let textColors = allCases.filter { $0 != .yellow }

    /// The colors offered for highlights.
    static let highlightColors = allCases

    var localizedName: LocalizedStringResource {
        switch self {
        case .red:
            "Red"
        case .orange:
            "Orange"
        case .yellow:
            "Yellow"
        case .green:
            "Green"
        case .blue:
            "Blue"
        case .purple:
            "Purple"
        }
    }

    /// The system color for this palette entry, which adapts to dark mode and increased contrast.
    var color: Color {
        switch self {
        case .red:
            .red
        case .orange:
            .orange
        case .yellow:
            .yellow
        case .green:
            .green
        case .blue:
            .blue
        case .purple:
            .purple
        }
    }

    /// The color behind highlighted text, light enough to keep the text readable.
    var highlightColor: Color {
        color.opacity(0.3)
    }
}

extension TextSize {
    /// The size relative to the surrounding text, so a title on the card's front is larger than a
    /// title on its back.
    var scale: CGFloat {
        switch self {
        case .title:
            1.6
        case .heading:
            1.35
        case .subheading:
            1.15
        case .body:
            1
        case .small:
            0.8
        }
    }

    /// Titles and headings are bold, like in Notes; `nil` keeps the surrounding weight.
    var weight: Font.Weight? {
        switch self {
        case .title, .heading:
            .bold
        case .subheading:
            .semibold
        case .body, .small:
            nil
        }
    }
}

extension AttributedString {
    /// `dynamicTypeSize` sizes the runs that have their own size; every other run follows the
    /// font of the `Text` showing it.
    init(_ text: RichText, rendering: RichTextRendering, dynamicTypeSize: DynamicTypeSize = .large) {
        self.init()

        for run in text.runs {
            let formatting = run.formatting
            var part = AttributedString(run.text)

            if rendering.showsSizes && formatting.size != .body {
                part.font = Self.font(for: formatting, rendering: rendering, dynamicTypeSize: dynamicTypeSize)
            } else {
                var intent: InlinePresentationIntent = []
                if formatting.style.contains(.bold) {
                    intent.insert(.stronglyEmphasized)
                }
                if formatting.style.contains(.italic) {
                    intent.insert(.emphasized)
                }
                if !intent.isEmpty {
                    part.inlinePresentationIntent = intent
                }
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
            if rendering.showsHighlights, let highlight = formatting.highlight {
                part.backgroundColor = highlight.highlightColor
            }

            append(part)
        }
    }

    private static func font(
        for formatting: TextFormatting,
        rendering: RichTextRendering,
        dynamicTypeSize: DynamicTypeSize
    ) -> Font {
        let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(dynamicTypeSize))
        let baseSize = UIFont.preferredFont(forTextStyle: rendering.textStyle.uiTextStyle, compatibleWith: traits).pointSize
        let weight = formatting.style.contains(.bold) ? .bold : formatting.size.weight ?? rendering.weight
        let font = Font.system(size: (baseSize * formatting.size.scale).rounded(), weight: weight)
        return formatting.style.contains(.italic) ? font.italic() : font
    }
}

private extension Font.TextStyle {
    var uiTextStyle: UIFont.TextStyle {
        switch self {
        case .largeTitle:
            .largeTitle
        case .title:
            .title1
        case .title2:
            .title2
        case .title3:
            .title3
        case .headline:
            .headline
        case .subheadline:
            .subheadline
        case .body:
            .body
        case .callout:
            .callout
        case .footnote:
            .footnote
        case .caption:
            .caption1
        case .caption2:
            .caption2
        @unknown default:
            .body
        }
    }
}

/// Formatted card text, sized for the person's Dynamic Type setting.
struct FormattedText: View {
    let text: RichText
    let rendering: RichTextRendering

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    init(_ text: RichText, rendering: RichTextRendering) {
        self.text = text
        self.rendering = rendering
    }

    var body: some View {
        Text(AttributedString(text, rendering: rendering, dynamicTypeSize: dynamicTypeSize))
            .font(.system(rendering.textStyle, weight: rendering.weight))
    }
}
