import Foundation

/// How the open Panel looks.
public enum Style: String, CaseIterable, Sendable {
    case solid
    case translucent
}

/// The user's saved choices.
public struct Settings: Equatable, Sendable {
    public var style = Style.solid

    public init() {}

    /// Reads saved choices; anything missing or unreadable keeps its default.
    public init(loadingFrom defaults: UserDefaults) {
        if let raw = defaults.string(forKey: "style"), let saved = Style(rawValue: raw) {
            style = saved
        }
    }

    public func save(to defaults: UserDefaults) {
        defaults.set(style.rawValue, forKey: "style")
    }
}
