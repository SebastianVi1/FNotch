import Foundation

/// The month that holds a given day, laid out as the weeks of a calendar grid. Plain data, so
/// the layout needs no EventKit and no view.
public struct CalendarMonth: Equatable, Sendable {
    public struct Day: Equatable, Sendable {
        public var number: Int
        public var isToday: Bool
    }

    /// Very short weekday names, in the calendar's first-weekday order (for example S M T W T F S).
    public var weekdaySymbols: [String]
    /// Rows of seven cells. `nil` fills the cells before the 1st and after the last day.
    public var weeks: [[Day?]]

    public init(containing now: Date, calendar: Calendar = .current) {
        let monthStart = calendar.dateInterval(of: .month, for: now)?.start ?? calendar.startOfDay(for: now)
        let dayCount = calendar.range(of: .day, in: .month, for: monthStart)?.count ?? 30
        let today = calendar.component(.day, from: now)

        // Weekday is 1...7 with 1 = Sunday; leading blanks count from the first weekday.
        let firstWeekday = calendar.component(.weekday, from: monthStart)
        let leading = (firstWeekday - calendar.firstWeekday + 7) % 7

        var cells: [Day?] = Array(repeating: nil, count: leading)
        cells += (1...dayCount).map { Day(number: $0, isToday: $0 == today) }
        while cells.count % 7 != 0 { cells.append(nil) }
        self.weeks = stride(from: 0, to: cells.count, by: 7).map { Array(cells[$0..<$0 + 7]) }

        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        self.weekdaySymbols = (0..<7).map { symbols[($0 + calendar.firstWeekday - 1) % 7] }
    }
}
