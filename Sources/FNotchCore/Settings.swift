import Foundation

/// How the open Panel looks.
public enum Style: String, CaseIterable, Sendable {
    case solid
    case translucent

    /// Solid is pure black, so only Translucent has color behind the Idle view.
    public var showsGlow: Bool { self == .translucent }
}

/// What the Idle view shows.
public enum IdleChoice: String, CaseIterable, Sendable {
    case clockAndWave
    case clockOnly
    case waveOnly

    public var showsClock: Bool { self != .waveOnly }
    public var showsWave: Bool { self != .clockOnly }
}

/// The user's saved choices.
public struct Settings: Equatable, Sendable {
    public var style = Style.solid
    public var idle = IdleChoice.clockAndWave
    public var musicPlayer = true

    private enum Key {
        static let style = "style"
        static let idle = "idle"
        static let musicPlayer = "musicPlayer"
    }

    public init() {}

    /// Reads saved choices; anything missing or unreadable keeps its default.
    public init(loadingFrom defaults: UserDefaults) {
        if let raw = defaults.string(forKey: Key.style), let saved = Style(rawValue: raw) {
            style = saved
        }
        if let raw = defaults.string(forKey: Key.idle), let saved = IdleChoice(rawValue: raw) {
            idle = saved
        }
        if defaults.object(forKey: Key.musicPlayer) is Bool {
            musicPlayer = defaults.bool(forKey: Key.musicPlayer)
        }
    }

    public func save(to defaults: UserDefaults) {
        defaults.set(style.rawValue, forKey: Key.style)
        defaults.set(idle.rawValue, forKey: Key.idle)
        defaults.set(musicPlayer, forKey: Key.musicPlayer)
    }
}
