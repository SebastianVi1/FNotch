import Foundation

/// One event of the Calendar widget. Plain data, so the logic needs no EventKit.
public struct CalendarItem: Identifiable, Equatable, Sendable {
    public var id: String
    public var title: String
    public var start: Date
    public var end: Date
    public var isAllDay: Bool
    /// The calendar's color as "#RRGGBB".
    public var colorHex: String

    public init(id: String, title: String, start: Date, end: Date, isAllDay: Bool, colorHex: String) {
        self.id = id
        self.title = title
        self.start = start
        self.end = end
        self.isAllDay = isAllDay
        self.colorHex = colorHex
    }
}

/// What the Calendar column shows. Plain state, so previews need no calendar access.
public enum CalendarDisplay: Equatable, Sendable {
    /// Not asked for: nothing has been requested or read.
    case rest
    /// Waiting for the answer to the permission question.
    case loading
    case today([CalendarItem])
    case denied
}

public enum CalendarItems {
    /// The items that overlap today (the day of `now`): all-day first, then by start, then title.
    public static func today(_ items: [CalendarItem], now: Date, calendar: Calendar = .current) -> [CalendarItem] {
        let startOfDay = calendar.startOfDay(for: now)
        guard let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay) else { return [] }
        return items
            .filter { item in
                if item.end > item.start { return item.start < endOfDay && item.end > startOfDay }
                // An event with no length belongs to the day it starts in.
                return item.start >= startOfDay && item.start < endOfDay
            }
            .sorted { a, b in
                if a.isAllDay != b.isAllDay { return a.isAllDay }
                if a.start != b.start { return a.start < b.start }
                let order = a.title.localizedCaseInsensitiveCompare(b.title)
                if order != .orderedSame { return order == .orderedAscending }
                return a.id < b.id
            }
    }

    /// Whether the item is over. All-day items never are, during their day.
    public static func hasEnded(_ item: CalendarItem, now: Date) -> Bool {
        !item.isAllDay && item.end <= now
    }

    /// "#RRGGBB" from sRGB components in 0...1; values outside are clamped.
    public static func hex(red: Double, green: Double, blue: Double) -> String {
        func byte(_ value: Double) -> Int { Int((min(1, max(0, value)) * 255).rounded()) }
        return String(format: "#%02X%02X%02X", byte(red), byte(green), byte(blue))
    }
}
