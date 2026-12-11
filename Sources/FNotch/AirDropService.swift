import AppKit

/// Sends files with the system's AirDrop, which opens its own recipient window. Does nothing
/// until the user drops or picks files. Receiving is not something an app can do through AirDrop.
@MainActor
enum AirDropService {
    /// Hands the files to AirDrop. False when there are none or AirDrop cannot take them.
    static func send(_ urls: [URL]) -> Bool {
        guard !urls.isEmpty,
              let service = NSSharingService(named: .sendViaAirDrop),
              service.canPerform(withItems: urls) else { return false }
        service.perform(withItems: urls)
        return true
    }
}
