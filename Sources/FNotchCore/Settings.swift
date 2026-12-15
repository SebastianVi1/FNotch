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
    public var panelSize = PanelSize.small
    public var mirror = false
    public var calendar = false
    public var pomodoro = false
    public var clipboardNotes = false
    /// The order of the Widget columns, left to right; always names every Widget once.
    public var widgetOrder = Widget.allCases
    /// Where the song's title and artist show while the Panel is closed.
    public var subtitle = SubtitlePlacement.off
    /// Hide the notch while something plays and another app's window covers the screen.
    public var hidesInFullScreen = true
    /// The name other LocalSend devices see for this app. A first launch makes one up.
    public var localSendAlias = ""

    private enum Key {
        static let style = "style"
        static let idle = "idle"
        static let musicPlayer = "musicPlayer"
        static let panelSize = "panelSize"
        static let mirror = "mirror"
        static let calendar = "calendar"
        static let pomodoro = "pomodoro"
        static let clipboardNotes = "clipboardNotes"
        static let widgetOrder = "widgetOrder"
        static let subtitle = "subtitle"
        static let hidesInFullScreen = "hidesInFullScreen"
        static let localSendAlias = "localSendAlias"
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
        if let raw = defaults.string(forKey: Key.panelSize), let saved = PanelSize(rawValue: raw) {
            panelSize = saved
        }
        if defaults.object(forKey: Key.mirror) is Bool {
            mirror = defaults.bool(forKey: Key.mirror)
        }
        if defaults.object(forKey: Key.calendar) is Bool {
            calendar = defaults.bool(forKey: Key.calendar)
        }
        if defaults.object(forKey: Key.pomodoro) is Bool {
            pomodoro = defaults.bool(forKey: Key.pomodoro)
        }
        if defaults.object(forKey: Key.clipboardNotes) is Bool {
            clipboardNotes = defaults.bool(forKey: Key.clipboardNotes)
        }
        if let raw = defaults.string(forKey: Key.subtitle), let saved = SubtitlePlacement(rawValue: raw) {
            subtitle = saved
        }
        if defaults.object(forKey: Key.hidesInFullScreen) is Bool {
            hidesInFullScreen = defaults.bool(forKey: Key.hidesInFullScreen)
        }
        if let saved = defaults.string(forKey: Key.localSendAlias).flatMap(LocalSendAlias.cleaned) {
            localSendAlias = saved
        } else {
            var generator = SystemRandomNumberGenerator()
            localSendAlias = LocalSendAlias.random(using: &generator)
        }
        if let saved = defaults.stringArray(forKey: Key.widgetOrder) {
            widgetOrder = Widget.complete(saved.compactMap(Widget.init(rawValue:)))
        }
    }

    public func save(to defaults: UserDefaults) {
        defaults.set(style.rawValue, forKey: Key.style)
        defaults.set(idle.rawValue, forKey: Key.idle)
        defaults.set(musicPlayer, forKey: Key.musicPlayer)
        defaults.set(panelSize.rawValue, forKey: Key.panelSize)
        defaults.set(mirror, forKey: Key.mirror)
        defaults.set(calendar, forKey: Key.calendar)
        defaults.set(pomodoro, forKey: Key.pomodoro)
        defaults.set(clipboardNotes, forKey: Key.clipboardNotes)
        defaults.set(widgetOrder.map(\.rawValue), forKey: Key.widgetOrder)
        defaults.set(subtitle.rawValue, forKey: Key.subtitle)
        defaults.set(hidesInFullScreen, forKey: Key.hidesInFullScreen)
        defaults.set(localSendAlias, forKey: Key.localSendAlias)
    }
}
