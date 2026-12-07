/// An optional column of the open Panel. The user orders the columns in Settings; the default
/// order is the case order below.
public enum Widget: String, CaseIterable, Hashable, Sendable {
    case mirror
    case calendar
    case pomodoro
    case clipboardNotes

    /// The name shown in Settings.
    public var title: String {
        switch self {
        case .mirror: "Mirror"
        case .calendar: "Calendar"
        case .pomodoro: "Pomodoro"
        case .clipboardNotes: "Clipboard notes"
        }
    }

    /// A full order: the widgets in `order`, first occurrence kept, then any that are missing
    /// in the default order. So a saved list from an older version still names every widget.
    public static func complete(_ order: [Widget]) -> [Widget] {
        var seen = Set<Widget>()
        var result = order.filter { seen.insert($0).inserted }
        result += allCases.filter { !seen.contains($0) }
        return result
    }

    /// `order` with `widget` moved `step` places (negative is earlier). Unchanged when that
    /// would go past either end, or when `widget` is not in `order`.
    public static func moving(_ widget: Widget, by step: Int, in order: [Widget]) -> [Widget] {
        guard let index = order.firstIndex(of: widget) else { return order }
        let target = index + step
        guard order.indices.contains(target) else { return order }
        var moved = order
        moved.remove(at: index)
        moved.insert(widget, at: target)
        return moved
    }
}
