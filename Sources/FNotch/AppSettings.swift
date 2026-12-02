import FNotchCore
import Foundation

/// The live, observable Settings. Every change is saved at once.
@MainActor @Observable
final class AppSettings {
    static let shared = AppSettings()

    var values = Settings(loadingFrom: .standard) {
        didSet { values.save(to: .standard) }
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
