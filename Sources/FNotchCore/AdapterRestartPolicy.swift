/// Decides whether to start the adapter again after it exits.
///
/// A failing adapter must not be restarted in a tight loop: short runs are retried after
/// growing pauses and then given up on, which leaves the Panel on the Idle view.
public struct AdapterRestartPolicy: Sendable {
    /// A run at least this long counts as healthy and clears the failure count.
    public static let healthyRunSeconds = 10.0
    public static let delays = [5.0, 30.0]

    private var shortRuns = 0

    public init() {}

    /// Seconds to wait before starting again, or nil to stop trying.
    public mutating func adapterExited(afterRunning seconds: Double) -> Double? {
        if seconds >= Self.healthyRunSeconds { shortRuns = 0 }
        shortRuns += 1
        return shortRuns <= Self.delays.count ? Self.delays[shortRuns - 1] : nil
    }
}
