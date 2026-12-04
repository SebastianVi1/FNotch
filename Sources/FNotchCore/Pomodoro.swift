import Foundation

/// Which half of the cycle the Pomodoro is in.
public enum PomodoroPhase: Equatable, Sendable {
    case focus
    case breakTime

    /// Fixed lengths, in seconds: 25 minutes of focus, 5 of break.
    public var duration: TimeInterval {
        switch self {
        case .focus: 1500
        case .breakTime: 300
        }
    }

    public var next: PomodoroPhase {
        switch self {
        case .focus: .breakTime
        case .breakTime: .focus
        }
    }
}

/// Whether the phase is waiting, counting down or on hold. Running stores the end `Date`,
/// not a counter, so the time stays right across sleep.
public enum PomodoroRun: Equatable, Sendable {
    /// Full duration, not started.
    case ready
    case running(endsAt: Date)
    case paused(remaining: TimeInterval)
}

/// The plain state a view draws; it needs no service, so previews need no timers.
public struct PomodoroDisplay: Equatable, Sendable {
    public var phase: PomodoroPhase
    public var run: PomodoroRun

    public init(phase: PomodoroPhase = .focus, run: PomodoroRun = .ready) {
        self.phase = phase
        self.run = run
    }

    /// Seconds left, never below 0.
    public func remaining(now: Date) -> TimeInterval {
        switch run {
        case .ready: phase.duration
        case .running(let endsAt): min(phase.duration, max(0, endsAt.timeIntervalSince(now)))
        case .paused(let remaining): min(phase.duration, max(0, remaining))
        }
    }

    /// How much of the phase has passed, from 0 to 1.
    public func progress(now: Date) -> Double {
        1 - remaining(now: now) / phase.duration
    }
}

/// The Pomodoro's state machine. Pure: it is told what time it is.
public struct PomodoroTimer: Equatable, Sendable {
    public private(set) var phase = PomodoroPhase.focus
    public private(set) var run = PomodoroRun.ready

    public init() {}

    /// The state as a view takes it.
    public var display: PomodoroDisplay { PomodoroDisplay(phase: phase, run: run) }

    /// Ready or paused starts (or resumes) counting down; running pauses.
    public mutating func toggle(now: Date) {
        switch run {
        case .ready:
            run = .running(endsAt: now.addingTimeInterval(phase.duration))
        case .running:
            run = .paused(remaining: remaining(now: now))
        case .paused(let remaining):
            run = .running(endsAt: now.addingTimeInterval(remaining))
        }
    }

    /// Back to focus, ready.
    public mutating func reset() {
        phase = .focus
        run = .ready
    }

    /// If running and the end has come, moves to the other phase, ready (it does not start by
    /// itself), and returns true.
    public mutating func advanceIfFinished(now: Date) -> Bool {
        guard case .running(let endsAt) = run, now >= endsAt else { return false }
        phase = phase.next
        run = .ready
        return true
    }

    /// A click. If the phase has run out (before the next tick), the click counts as the finish:
    /// it moves to the other phase, ready, and returns true (the caller plays the sound and
    /// fires the callback). Otherwise it toggles and returns false.
    public mutating func press(now: Date) -> Bool {
        if advanceIfFinished(now: now) { return true }
        toggle(now: now)
        return false
    }

    public var isRunning: Bool {
        if case .running = run { true } else { false }
    }

    public func remaining(now: Date) -> TimeInterval { display.remaining(now: now) }
    public func progress(now: Date) -> Double { display.progress(now: now) }
}
