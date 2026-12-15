/// Settings › Claude Usage. Off until the user turns it on.
public struct ClaudeUsageSettings: Codable, Sendable, Equatable {
    /// What the notch shows while nobody points at it.
    public enum Style: String, Codable, Sendable, CaseIterable {
        case sessionAndWeek, sessionOnly, weekOnly, sessionAndReset, hidden

        public var title: String {
            switch self {
            case .sessionAndWeek: "Session and week"
            case .sessionOnly: "Session only (left)"
            case .weekOnly: "Week only (right)"
            case .sessionAndReset: "Session and time to reset"
            case .hidden: "Nothing until I point at it"
            }
        }

        /// Left of the notch; nil leaves that side empty.
        public var left: Wing? {
            switch self {
            case .sessionAndWeek, .sessionOnly, .sessionAndReset: .sessionPercent
            case .weekOnly, .hidden: nil
            }
        }

        /// Right of the notch; nil leaves that side empty.
        public var right: Wing? {
            switch self {
            case .sessionAndWeek, .weekOnly: .weekPercent
            case .sessionAndReset: .sessionReset
            case .sessionOnly, .hidden: nil
            }
        }
    }

    /// What one side of the notch shows.
    public enum Wing: Sendable {
        case sessionPercent, weekPercent, sessionReset
    }

    public var isOn = false
    public var style = Style.sessionAndWeek

    public init() {}

    private enum CodingKeys: String, CodingKey {
        case isOn, style
    }

    /// Missing or unknown values keep their defaults.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        isOn = (try? container.decodeIfPresent(Bool.self, forKey: .isOn)) ?? false
        style = (try? container.decodeIfPresent(Style.self, forKey: .style)) ?? .sessionAndWeek
    }
}
