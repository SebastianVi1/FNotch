import Foundation

/// How the open Panel looks.
public enum Style: String, CaseIterable, Sendable {
    case solid
    case translucent
}

/// What the Idle view shows.
public enum IdleChoice: String, CaseIterable, Sendable {
    case clockAndWave
    case clockOnly
    case waveOnly
}

/// The user's saved choices.
public struct Settings: Equatable, Sendable {
    public var style = Style.solid
    public var idle = IdleChoice.clockAndWave
    public var musicPlayer = true

    public init() {}

    /// Reads saved choices; anything missing or unreadable keeps its default.
    public init(loadingFrom defaults: UserDefaults) {
        if let raw = defaults.string(forKey: "style"), let saved = Style(rawValue: raw) {
            style = saved
        }
        if let raw = defaults.string(forKey: "idle"), let saved = IdleChoice(rawValue: raw) {
            idle = saved
        }
        if defaults.object(forKey: "musicPlayer") is Bool {
            musicPlayer = defaults.bool(forKey: "musicPlayer")
        }
    }

    public func save(to defaults: UserDefaults) {
        defaults.set(style.rawValue, forKey: "style")
        defaults.set(idle.rawValue, forKey: "idle")
        defaults.set(musicPlayer, forKey: "musicPlayer")
    }
}
