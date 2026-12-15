import FNotchCore
import Foundation

/// The live, observable Settings. Every change is saved at once.
@MainActor @Observable
final class AppSettings {
    static let shared = AppSettings()

    var values = Settings(loadingFrom: .standard) {
        didSet { values.save(to: .standard) }
    }

    /// Saves what loading made up, so the LocalSend alias is the same at the next launch.
    private init() {
        values.save(to: .standard)
    }

    /// How long the Panel is held open after its size or a Widget changes, or a Pomodoro phase ends.
    private static let holdDuration = Duration.seconds(2)

    /// True for about 2 s after the Panel size or the Mirror changes, so the user sees it;
    /// never saved.
    private(set) var isHoldingPanelOpen = false
    @ObservationIgnored private var holdTask: Task<Void, Never>?

    func holdPanelOpen() {
        holdTask?.cancel()
        isHoldingPanelOpen = true
        holdTask = Task {
            try? await Task.sleep(for: Self.holdDuration)
            guard !Task.isCancelled else { return }
            isHoldingPanelOpen = false
        }
    }

    var panelSize: PanelSize {
        get { values.panelSize }
        set {
            guard newValue != values.panelSize else { return }
            values.panelSize = newValue
            holdPanelOpen()
        }
    }

    var idle: IdleChoice {
        get { values.idle }
        set { values.idle = newValue }
    }

    var style: Style {
        get { values.style }
        set { values.style = newValue }
    }

    var musicPlayer: Bool {
        get { values.musicPlayer }
        set { values.musicPlayer = newValue }
    }

    var mirror: Bool {
        get { values.mirror }
        set {
            guard newValue != values.mirror else { return }
            values.mirror = newValue
            holdPanelOpen()
        }
    }

    var calendar: Bool {
        get { values.calendar }
        set {
            guard newValue != values.calendar else { return }
            values.calendar = newValue
            holdPanelOpen()
        }
    }

    var pomodoro: Bool {
        get { values.pomodoro }
        set {
            guard newValue != values.pomodoro else { return }
            values.pomodoro = newValue
            holdPanelOpen()
        }
    }

    /// The order of the Widget columns. Reordering holds the Panel open briefly so the user sees it.
    var widgetOrder: [Widget] {
        get { values.widgetOrder }
        set {
            guard newValue != values.widgetOrder else { return }
            values.widgetOrder = newValue
            holdPanelOpen()
        }
    }

    var subtitle: SubtitlePlacement {
        get { values.subtitle }
        set { values.subtitle = newValue }
    }

    var hidesInFullScreen: Bool {
        get { values.hidesInFullScreen }
        set { values.hidesInFullScreen = newValue }
    }

    /// Applies a preset to everything it sets, and holds the Panel open so the change shows.
    func apply(_ preset: SettingsPreset) {
        values = preset.applied(to: values)
        holdPanelOpen()
    }

    var clipboardNotes: Bool {
        get { values.clipboardNotes }
        set {
            guard newValue != values.clipboardNotes else { return }
            values.clipboardNotes = newValue
            holdPanelOpen()
        }
    }

    /// The name other LocalSend devices see. Text with nothing in it is ignored.
    var localSendAlias: String {
        get { values.localSendAlias }
        set {
            guard let alias = LocalSendAlias.cleaned(newValue), alias != values.localSendAlias else { return }
            values.localSendAlias = alias
        }
    }

    /// Replaces the LocalSend alias with a new made-up one.
    func rollLocalSendAlias() {
        var generator = SystemRandomNumberGenerator()
        values.localSendAlias = LocalSendAlias.random(using: &generator)
    }
}
