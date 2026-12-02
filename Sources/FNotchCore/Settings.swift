import CoreGraphics
import Foundation

/// How the open Panel looks.
public enum Style: String, CaseIterable, Sendable {
    case solid
    case translucent
    case blackAndWhite

    /// The others are pure black, so only Translucent has color behind the Idle view.
    public var showsGlow: Bool { self == .translucent }

    /// Whether the wave and album art keep their colors.
    public var showsColor: Bool { self != .blackAndWhite }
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
    /// Size of the open Panel: X is the width, Y the height. Kept within the allowed ranges.
    public var panelSize = PanelGeometry.defaultOpenSize {
        didSet { panelSize = Self.allowed(panelSize) }
    }

    private enum Key {
        static let style = "style"
        static let idle = "idle"
        static let musicPlayer = "musicPlayer"
        static let panelWidth = "panelWidth"
        static let panelHeight = "panelHeight"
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
        var size = panelSize
        if let width = defaults.object(forKey: Key.panelWidth) as? Double { size.width = width }
        if let height = defaults.object(forKey: Key.panelHeight) as? Double { size.height = height }
        panelSize = Self.allowed(size)
    }

    public func save(to defaults: UserDefaults) {
        defaults.set(style.rawValue, forKey: Key.style)
        defaults.set(idle.rawValue, forKey: Key.idle)
        defaults.set(musicPlayer, forKey: Key.musicPlayer)
        defaults.set(Double(panelSize.width), forKey: Key.panelWidth)
        defaults.set(Double(panelSize.height), forKey: Key.panelHeight)
    }

    private static func allowed(_ size: CGSize) -> CGSize {
        func clamp(_ value: CGFloat, _ range: ClosedRange<CGFloat>, _ fallback: CGFloat) -> CGFloat {
            value.isFinite ? min(max(value, range.lowerBound), range.upperBound) : fallback
        }
        return CGSize(width: clamp(size.width, PanelGeometry.widthRange, PanelGeometry.defaultOpenSize.width),
                      height: clamp(size.height, PanelGeometry.heightRange, PanelGeometry.defaultOpenSize.height))
    }
}
