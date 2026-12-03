import FNotchCore
import Foundation

/// The live, observable Settings. Every change is saved at once.
@MainActor @Observable
final class AppSettings {
    static let shared = AppSettings()

    var values = Settings(loadingFrom: .standard) {
        didSet { values.save(to: .standard) }
    }

    /// How long the Panel is held open after its size changes.
    private static let sizeHold = Duration.seconds(2)

    /// True for about 2 s after the Panel size changes, so the user sees it; never saved.
    private(set) var isShowingPanelSize = false
    @ObservationIgnored private var showingTask: Task<Void, Never>?

    var panelSize: PanelSize {
        get { values.panelSize }
        set {
            guard newValue != values.panelSize else { return }
            values.panelSize = newValue
            showingTask?.cancel()
            isShowingPanelSize = true
            showingTask = Task {
                try? await Task.sleep(for: Self.sizeHold)
                guard !Task.isCancelled else { return }
                isShowingPanelSize = false
            }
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
}
