/// Decides when the Panel is open. Independent of the screen and the system: it is told
/// where the pointer is and what time it is, and reports the result.
public struct PanelBehavior: Sendable {
    public static let openDelay = 0.1
    public static let closeDelay = 0.3

    public private(set) var isOpen = false
    /// What the user chose the Idle view to show.
    public var idle = IdleChoice.clockAndWave
    public var showsClock: Bool { idle != .waveOnly }
    public var showsWave: Bool { idle != .clockOnly }
    private var pending: (opens: Bool, due: Double)?

    /// When the state next changes if nothing else happens; nil when nothing is pending.
    /// Lets the caller sleep until then instead of polling.
    public var nextChange: Double? { pending?.due }

    public init(idle: IdleChoice = .clockAndWave) { self.idle = idle }

    public mutating func pointer(overPanel: Bool, at now: Double) {
        time(passesTo: now)
        if overPanel == isOpen {
            pending = nil
        } else if pending == nil {
            pending = (overPanel, now + (overPanel ? Self.openDelay : Self.closeDelay))
        }
    }

    public mutating func time(passesTo now: Double) {
        if let pending, now >= pending.due {
            isOpen = pending.opens
            self.pending = nil
        }
    }
}
