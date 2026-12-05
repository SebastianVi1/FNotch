import FNotchCore
import SwiftUI

/// The Pomodoro column of the open Panel, wired to the model. It only draws the timer's
/// state; the service keeps the time.
struct PomodoroView: View {
    let model: PanelModel

    var body: some View {
        PomodoroColumn(display: model.pomodoro.display, showsColor: model.style.showsColor,
                       onToggle: model.togglePomodoro, onReset: model.resetPomodoro)
    }
}

/// The column itself: a rounded tile that clears the Panel's bottom corner. A click anywhere
/// on it starts, pauses or resumes; the small reset button goes back to focus, ready.
struct PomodoroColumn: View {
    let display: PomodoroDisplay
    var showsColor = true
    var onToggle: () -> Void = {}
    var onReset: () -> Void = {}
    @Environment(\.panelScale) private var s

    var body: some View {
        tile
            .clipShape(RoundedRectangle(cornerRadius: 12 * s, style: .continuous))
            // Kept well inside the Panel's 44-point bottom corner.
            .padding(.leading, 12 * s)
            .padding(.trailing, 16 * s)
            .padding(.top, 4 * s)
            .padding(.bottom, 14 * s)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// Ticks once a second only while running; ready and paused never change by themselves.
    @ViewBuilder
    private var tile: some View {
        if case .running = display.run {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                content(now: context.date)
            }
        } else {
            content(now: Date())
        }
    }

    private var isRestingFocus: Bool {
        display.phase == .focus && display.run == .ready
    }

    private func content(now: Date) -> some View {
        let seconds = Int(display.remaining(now: now).rounded(.up))
        // The toggle button sits under everything; the reset button is its sibling, never
        // nested, so a click on it does not also toggle.
        return ZStack(alignment: .topTrailing) {
            Button(action: onToggle) {
                face(seconds: seconds, progress: display.progress(now: now))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.white.opacity(0.07))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(
                "Pomodoro, \(phaseName), \(Self.spoken(seconds)) left, \(stateName)")
            .accessibilityHint("Starts or pauses the timer")
            if !isRestingFocus {
                Button(action: onReset) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 9 * s, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.7))
                        .frame(width: 22 * s, height: 22 * s)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Reset timer")
            }
        }
    }

    private func face(seconds: Int, progress: Double) -> some View {
        VStack(spacing: 4 * s) {
            Text(phaseName)
                .font(.system(size: 11 * s, weight: .semibold))
                .foregroundStyle(.white.opacity(0.85))
                .lineLimit(1)
            ZStack {
                Circle().stroke(.white.opacity(0.15), lineWidth: 4 * s)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(ringColor, style: StrokeStyle(lineWidth: 4 * s, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 0.3), value: progress)
                Text(Self.clock(seconds))
                    .font(.system(size: 14 * s, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .lineLimit(1).minimumScaleFactor(0.7)
                    .padding(.horizontal, 8 * s)
            }
            .frame(width: 60 * s, height: 60 * s)
            // Always takes its line, so the ring does not move when the text appears.
            Text(status)
                .font(.system(size: 9 * s))
                .foregroundStyle(.white.opacity(0.6))
                .lineLimit(1).minimumScaleFactor(0.7)
                .frame(height: 11 * s)
        }
        .padding(.horizontal, 6 * s)
        .accessibilityHidden(true)
    }

    private var phaseName: String { display.phase == .focus ? "Focus" : "Break" }

    private var stateName: String {
        switch display.run {
        case .ready: "ready"
        case .running: "running"
        case .paused: "paused"
        }
    }

    private var status: String {
        switch display.run {
        case .ready: "Click to start"
        case .paused: "Paused"
        case .running: ""
        }
    }

    /// Red-orange for focus and green for a break; white and gray in Black and white.
    private var ringColor: Color {
        let focus = display.phase == .focus
        guard showsColor else { return focus ? .white : .white.opacity(0.6) }
        return focus ? Color(red: 1, green: 0.35, blue: 0.22) : Color(red: 0.2, green: 0.8, blue: 0.4)
    }

    private static func clock(_ seconds: Int) -> String {
        String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    private static func spoken(_ seconds: Int) -> String {
        let minutes = seconds / 60, rest = seconds % 60
        func unit(_ n: Int, _ name: String) -> String { "\(n) \(name)\(n == 1 ? "" : "s")" }
        if minutes == 0 { return unit(rest, "second") }
        if rest == 0 { return unit(minutes, "minute") }
        return "\(unit(minutes, "minute")) \(unit(rest, "second"))"
    }
}
