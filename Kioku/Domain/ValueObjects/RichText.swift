/// Card text with formatting, as a sequence of runs that each share one `TextFormatting`.
///
/// Runs are always normalized: none is empty, and no two neighbors share the same formatting.
/// Two values that look the same are therefore equal.
nonisolated struct RichText: Hashable, Sendable {
    nonisolated struct Run: Hashable, Sendable, Codable {
        var text: String
        var formatting: TextFormatting

        init(_ text: String, formatting: TextFormatting = .plain) {
            self.text = text
            self.formatting = formatting
        }

        private enum CodingKeys: String, CodingKey {
            case text
            case formatting
        }

        init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            text = try container.decode(String.self, forKey: .text)
            formatting = try container.decodeIfPresent(TextFormatting.self, forKey: .formatting) ?? .plain
        }

        func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(text, forKey: .text)
            if formatting != .plain {
                try container.encode(formatting, forKey: .formatting)
            }
        }
    }

    private(set) var runs: [Run]

    init(runs: [Run]) {
        self.runs = Self.normalized(runs)
    }

    /// Unformatted text, such as a card stored before formatting existed.
    init(_ plainText: String) {
        self.init(runs: [Run(plainText)])
    }

    static let empty = RichText(runs: [])

    /// The characters without formatting, for search, speech and storage alongside the runs.
    var plainText: String {
        runs.map(\.text).joined()
    }

    /// Whether every run uses the default formatting.
    var isUnformatted: Bool {
        runs.allSatisfy { $0.formatting == .plain }
    }

    /// Whether the text has nothing but whitespace.
    var isBlank: Bool {
        runs.allSatisfy { $0.text.allSatisfy(\.isWhitespace) }
    }

    /// The text without leading and trailing whitespace or newlines, keeping the formatting of
    /// everything in between.
    func trimmed() -> RichText {
        var runs = runs

        while let first = runs.first {
            let text = String(first.text.drop(while: \.isWhitespace))
            if text.isEmpty {
                runs.removeFirst()
            } else {
                runs[0].text = text
                break
            }
        }

        while let last = runs.last {
            let text = String(last.text.reversed().drop(while: \.isWhitespace).reversed())
            if text.isEmpty {
                runs.removeLast()
            } else {
                runs[runs.count - 1].text = text
                break
            }
        }

        return RichText(runs: runs)
    }

    private static func normalized(_ runs: [Run]) -> [Run] {
        var result: [Run] = []
        for run in runs where !run.text.isEmpty {
            if let last = result.last, last.formatting == run.formatting {
                result[result.count - 1].text += run.text
            } else {
                result.append(run)
            }
        }
        return result
    }
}

/// Encoded as the bare array of runs; decoding normalizes them again.
nonisolated extension RichText: Codable {
    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        self.init(runs: try container.decode([Run].self))
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(runs)
    }
}

/// Lets unformatted text be written as a literal, such as `front: "猫"`.
nonisolated extension RichText: ExpressibleByStringLiteral {
    init(stringLiteral value: String) {
        self.init(value)
    }
}
