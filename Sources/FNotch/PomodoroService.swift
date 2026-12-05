import AppKit
import FNotchCore
import Foundation

/// The clock behind the Pomodoro widget.
///
/// An exception to the other Widgets: it keeps running while the Panel is closed and through
/// display sleep, screen lock and user switch. Only `toggle()` (pause), `reset()` and `stop()`
/// end it. The end is a wall-clock `Date`, so time stays right across sleep, and a phase that
/// ended during sleep finishes on the next tick after wake.
///
/// It ticks once a second only while running; otherwise it does no work at all. It publishes
/// only state changes: views redraw each second themselves (`TimelineView`).
@MainActor @Observable
final class PomodoroService {
    private(set) var timer = PomodoroTimer()

    /// What views draw: `display.remaining(now:)` and `display.progress(now:)`.
    var display: PomodoroDisplay { timer.display }

    /// Called after a phase ends (the sound has played). The controller opens the Panel briefly.
    @ObservationIgnored var onPhaseEnded: (() -> Void)?

    @ObservationIgnored private var tick: Task<Void, Never>?

    /// Kept here so the sound is not released before it finishes playing.
    @ObservationIgnored private let endSound = NSSound(named: "Glass")

    /// A click on the column: ready or paused starts, running pauses. A click that lands after
    /// the phase has already run out (before the next tick) counts as the finish, not a pause.
    func toggle() {
        if timer.press(now: Date()) {
            phaseDidEnd()
        } else {
            updateTicking()
        }
    }

    /// Back to focus, ready.
    func reset() {
        timer.reset()
        updateTicking()
    }

    /// Resets and cancels the tick, with no sound and no callback. Used when the Widget is removed.
    func stop() {
        reset()
    }

    /// The tick runs only while the timer does, and checks the wall clock each second.
    private func updateTicking() {
        guard timer.isRunning else {
            tick?.cancel()
            tick = nil
            return
        }
        guard tick == nil else { return }
        tick = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled, let self else { return }
                if self.finishIfDue(now: Date()) { return }
            }
        }
    }

    /// Plays the sound, moves on to the other phase (ready) and tells the controller.
    private func finishIfDue(now: Date) -> Bool {
        guard timer.advanceIfFinished(now: now) else { return false }
        phaseDidEnd()
        return true
    }

    /// The timer has already moved on: stop ticking, play the sound, tell the controller.
    private func phaseDidEnd() {
        updateTicking()
        endSound?.stop()
        endSound?.play()
        onPhaseEnded?()
    }
}
