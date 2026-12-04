/// Emphasis that can be combined on the same text.
nonisolated struct TextStyle: OptionSet, Hashable, Sendable, Codable {
    let rawValue: Int

    static let bold = TextStyle(rawValue: 1 << 0)
    static let italic = TextStyle(rawValue: 1 << 1)
    static let underline = TextStyle(rawValue: 1 << 2)
    static let strikethrough = TextStyle(rawValue: 1 << 3)
}

/// A size named by its role, so the interface can map it to a Dynamic Type style relative to
/// where the text is shown.
nonisolated enum TextSize: String, CaseIterable, Sendable, Codable {
    case title
    case heading
    case subheading
    case body
    case small
}

/// A color from the app's fixed palette. Stored by name, so the interface can map it to a system
/// color that adapts to dark mode and increased contrast.
nonisolated enum TextColor: String, CaseIterable, Sendable, Codable {
    case red
    case orange
    case yellow
    case green
    case blue
    case purple
}

/// Everything that describes how a piece of card text looks.
///
/// Encoding leaves out values equal to the defaults and decoding fills in missing keys, so the
/// stored JSON stays small and attributes added later need no migration.
nonisolated struct TextFormatting: Hashable, Sendable {
    var style: TextStyle
    var size: TextSize
    var color: TextColor?
    var highlight: TextColor?

    init(style: TextStyle = [], size: TextSize = .body, color: TextColor? = nil, highlight: TextColor? = nil) {
        self.style = style
        self.size = size
        self.color = color
        self.highlight = highlight
    }

    static let plain = TextFormatting()
}

nonisolated extension TextFormatting: Codable {
    private enum CodingKeys: String, CodingKey {
        case style
        case size
        case color
        case highlight
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        style = try container.decodeIfPresent(TextStyle.self, forKey: .style) ?? []
        size = try container.decodeIfPresent(TextSize.self, forKey: .size) ?? .body
        color = try container.decodeIfPresent(TextColor.self, forKey: .color)
        highlight = try container.decodeIfPresent(TextColor.self, forKey: .highlight)
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        if !style.isEmpty {
            try container.encode(style, forKey: .style)
        }
        if size != .body {
            try container.encode(size, forKey: .size)
        }
        try container.encodeIfPresent(color, forKey: .color)
        try container.encodeIfPresent(highlight, forKey: .highlight)
    }
}
