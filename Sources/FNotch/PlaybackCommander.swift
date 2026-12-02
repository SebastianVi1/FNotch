import FNotchCore
import Foundation

/// Asks the player to act by running the adapter's short-lived `send` command in a child
/// process. Nothing is printed on success; the stream reports the result.
@MainActor
enum PlaybackCommander {
    /// The full command line for `command`, or nil when the adapter is not in the app.
    static func commandLine(for command: PlaybackCommand) -> [String]? {
        guard let (script, framework) = NowPlayingMonitor.adapterPaths() else { return nil }
        return [script.path, framework.path] + command.adapterArguments
    }

    static func send(_ command: PlaybackCommand) {
        guard let arguments = commandLine(for: command) else { return }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/perl")
        process.arguments = arguments
        process.qualityOfService = .userInitiated
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        process.standardInput = FileHandle.nullDevice
        try? process.run()
    }
}
