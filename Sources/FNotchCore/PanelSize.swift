import CoreGraphics

/// The size of the open Panel.
public enum PanelSize: String, CaseIterable, Sendable {
    case small
    case medium

    // Change these to try other sizes; content scales with the width.
    public var size: CGSize {
        switch self {
        case .small: CGSize(width: 400, height: 154)
        case .medium: CGSize(width: 480, height: 178)
        }
    }

    /// How much bigger than `.small` the Panel is, by width.
    public var scale: CGFloat { size.width / PanelSize.small.size.width }

    /// The width of the Mirror column, which grows with the Panel.
    public var mirrorWidth: CGFloat { 130 * scale }

    /// The width of the Calendar column, which grows with the Panel.
    public var calendarWidth: CGFloat { 170 * scale }

    /// The width of the Pomodoro column, which grows with the Panel.
    public var pomodoroWidth: CGFloat { 120 * scale }

    /// The width of the Clipboard notes column, which grows with the Panel.
    public var clipboardWidth: CGFloat { 150 * scale }

    /// The width of one Widget's column (its divider included).
    public func width(of widget: Widget) -> CGFloat {
        switch widget {
        case .mirror: mirrorWidth
        case .calendar: calendarWidth
        case .pomodoro: pomodoroWidth
        case .clipboardNotes: clipboardWidth
        }
    }

    /// The size of the open Panel, wider by the column of each Widget that is added.
    public func openSize(widgets: Set<Widget>) -> CGSize {
        let extra = Widget.allCases.reduce(CGFloat(0)) { $0 + (widgets.contains($1) ? width(of: $1) : 0) }
        return CGSize(width: size.width + extra, height: size.height)
    }
}
