/// A ready-made set of choices. Applying one changes the look, the Widgets and the subtitle; it
/// leaves the music player and the full-screen rule as they are.
public enum SettingsPreset: String, CaseIterable, Sendable {
    case minimal
    case music
    case focus
    case everything

    public var title: String {
        switch self {
        case .minimal: "Minimal"
        case .music: "Music"
        case .focus: "Focus"
        case .everything: "Everything"
        }
    }

    /// The choices this preset sets, over `settings`.
    public func applied(to settings: Settings) -> Settings {
        var result = settings
        switch self {
        case .minimal:
            result.style = .solid
            result.idle = .clockOnly
            result.panelSize = .small
            result.mirror = false
            result.calendar = false
            result.pomodoro = false
            result.clipboardNotes = false
            result.subtitle = .off
        case .music:
            result.style = .translucent
            result.idle = .clockAndWave
            result.panelSize = .medium
            result.mirror = false
            result.calendar = false
            result.pomodoro = false
            result.clipboardNotes = false
            result.subtitle = .below
        case .focus:
            result.style = .solid
            result.idle = .clockOnly
            result.panelSize = .medium
            result.mirror = false
            result.calendar = true
            result.pomodoro = true
            result.clipboardNotes = true
            result.subtitle = .off
        case .everything:
            result.style = .translucent
            result.idle = .clockAndWave
            result.panelSize = .medium
            result.mirror = true
            result.calendar = true
            result.pomodoro = true
            result.clipboardNotes = true
            result.subtitle = .below
        }
        return result
    }
}
