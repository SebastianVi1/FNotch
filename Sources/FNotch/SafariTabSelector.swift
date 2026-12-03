import FNotchCore
import Foundation

/// Runs the Safari tab script in a child process without waiting for it. A denied
/// permission or a missing tab is silent: Safari is already in front.
enum SafariTabSelector {
    static func select(title: String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = SafariTab.arguments(title: title)
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try? process.run()
    }
}
