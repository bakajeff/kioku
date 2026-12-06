import SwiftUI

/// The formatting controls above the keyboard. Each control shows the formatting of the
/// selection, and changes the selection or, at an insertion point, the text typed next.
struct FormattingBar: View {
    let formatting: SelectionFormatting
    let toggle: (TextStyle) -> Void
    let setSize: (TextSize) -> Void
    let setColor: (TextColor?) -> Void
    let setHighlight: (TextColor?) -> Void
    let clear: () -> Void
    @Binding var isShowingColors: Bool

    var body: some View {
        HStack(spacing: 2) {
            sizeMenu

            styleButton(.bold, systemImage: "bold", title: "Bold", identifier: "bold")
            styleButton(.italic, systemImage: "italic", title: "Italic", identifier: "italic")
            styleButton(.underline, systemImage: "underline", title: "Underline", identifier: "underline")
            styleButton(.strikethrough, systemImage: "strikethrough", title: "Strikethrough", identifier: "strikethrough")

            colorButton

            Button(action: clear) {
                barIcon("eraser")
            }
            .accessibilityLabel(Text("Clear Formatting"))
            .accessibilityIdentifier("cardEditor.format.clear")
        }
        .buttonStyle(.plain)
        .padding(4)
        .glassEffect(.regular.interactive(), in: .capsule)
        .padding(.horizontal)
        .padding(.bottom, 8)
    }

    private var sizeMenu: some View {
        Menu {
            Picker(
                selection: Binding(
                    get: { formatting.size },
                    set: { size in
                        if let size {
                            setSize(size)
                        }
                    }
                )
            ) {
                ForEach(TextSize.allCases, id: \.self) { size in
                    Text(size.localizedName)
                        .tag(Optional(size))
                }
            } label: {
                Text("Text Size")
            }
        } label: {
            barIcon("textformat.size")
        }
        .menuOrder(.fixed)
        .accessibilityLabel(Text("Text Size"))
        .accessibilityValue(formatting.size.map { Text($0.localizedName) } ?? Text(verbatim: ""))
        .accessibilityIdentifier("cardEditor.format.size")
    }

    private func styleButton(
        _ style: TextStyle,
        systemImage: String,
        title: LocalizedStringResource,
        identifier: String
    ) -> some View {
        let isOn = formatting.style.contains(style)

        return Button {
            toggle(style)
        } label: {
            barIcon(systemImage, isOn: isOn)
        }
        .accessibilityLabel(Text(title))
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier("cardEditor.format.\(identifier)")
    }

    private var colorButton: some View {
        Button {
            isShowingColors = true
        } label: {
            Image(systemName: "paintpalette")
                .symbolRenderingMode(.multicolor)
                .font(.body.weight(.medium))
                .frame(width: 44, height: 44)
                .contentShape(.circle)
        }
        .accessibilityLabel(Text("Color"))
        .accessibilityIdentifier("cardEditor.format.color")
        .popover(isPresented: $isShowingColors) {
            ColorPalette(formatting: formatting, setColor: setColor, setHighlight: setHighlight)
                .presentationCompactAdaptation(.popover)
        }
    }

    private func barIcon(_ systemImage: String, isOn: Bool = false) -> some View {
        Image(systemName: systemImage)
            .font(.body.weight(.medium))
            .foregroundStyle(isOn ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
            .frame(width: 44, height: 44)
            .background(isOn ? AnyShapeStyle(.tint.opacity(0.18)) : AnyShapeStyle(.clear), in: .circle)
            .contentShape(.circle)
    }
}

/// The fixed palettes for text color and highlight. Yellow is only offered as a highlight.
private struct ColorPalette: View {
    let formatting: SelectionFormatting
    let setColor: (TextColor?) -> Void
    let setHighlight: (TextColor?) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            row(
                title: "Text Color",
                colors: TextColor.textColors,
                selected: formatting.color,
                fill: \.color,
                identifier: "color",
                set: setColor
            )
            row(
                title: "Highlight",
                colors: TextColor.highlightColors,
                selected: formatting.highlight,
                fill: \.highlightColor,
                identifier: "highlight",
                set: setHighlight
            )
        }
        .padding()
    }

    private func row(
        title: LocalizedStringResource,
        colors: [TextColor],
        selected: TextColor?,
        fill: KeyPath<TextColor, Color>,
        identifier: String,
        set: @escaping (TextColor?) -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                swatch(
                    name: "None",
                    isSelected: selected == nil,
                    identifier: "cardEditor.\(identifier).none"
                ) {
                    set(nil)
                } content: {
                    Image(systemName: "nosign")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }

                ForEach(colors, id: \.self) { color in
                    swatch(
                        name: color.localizedName,
                        isSelected: selected == color,
                        identifier: "cardEditor.\(identifier).\(color.rawValue)"
                    ) {
                        set(color)
                    } content: {
                        Circle()
                            .fill(color[keyPath: fill])
                    }
                }
            }
        }
    }

    private func swatch(
        name: LocalizedStringResource,
        isSelected: Bool,
        identifier: String,
        action: @escaping () -> Void,
        @ViewBuilder content: () -> some View
    ) -> some View {
        Button(action: action) {
            content()
                .frame(width: 32, height: 32)
                .padding(3)
                .overlay {
                    if isSelected {
                        Circle()
                            .strokeBorder(.tint, lineWidth: 2)
                    }
                }
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(name))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier(identifier)
    }
}

extension TextSize {
    var localizedName: LocalizedStringResource {
        switch self {
        case .title:
            "Title"
        case .heading:
            "Heading"
        case .subheading:
            "Subheading"
        case .body:
            "Body"
        case .small:
            "Small"
        }
    }
}

#if DEBUG
#Preview("Formatting Bar") {
    @Previewable @State var isShowingColors = false

    VStack {
        Spacer()
        FormattingBar(
            formatting: SelectionFormatting(style: [.bold, .underline], size: .body, color: .blue),
            toggle: { _ in },
            setSize: { _ in },
            setColor: { _ in },
            setHighlight: { _ in },
            clear: {},
            isShowingColors: $isShowingColors
        )
    }
}
#endif
