import FNotchCore
import Foundation

/// The live, observable Settings. Every change is saved at once.
@MainActor @Observable
final class AppSettings {
    static let shared = AppSettings()

    var values = Settings(loadingFrom: .standard) {
        didSet { values.save(to: .standard) }
    }

    var style: Style {
        get { values.style }
        set { values.style = newValue }
    }
}
