import AppKit
import FNotchCore
import SwiftUI

/// The Calendar column of the open Panel, wired to the model. It only shows what the
/// service has read; this view never asks for access or reads events itself.
struct CalendarView: View {
    let model: PanelModel

    var body: some View {
        CalendarColumn(display: model.calendar.display, showsColor: model.style.showsColor,
                       onTap: model.tapCalendar, openCalendarSettings: Self.openCalendarSettings)
    }

    private static func openCalendarSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars") {
            NSWorkspace.shared.open(url)
        }
    }
}

/// The column itself: a rounded tile that clears the Panel's bottom corner. A click turns
/// the Calendar on from rest and back to rest from the list, the empty tile and the denied
/// tile; only the loading tile ignores clicks.
struct CalendarColumn: View {
    let display: CalendarDisplay
    var showsColor = true
    var onTap: () -> Void = {}
    var openCalendarSettings: () -> Void = {}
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

    @ViewBuilder
    private var tile: some View {
        switch display {
        case .rest:
            Button(action: onTap) {
                VStack(spacing: 4 * s) {
                    Image(systemName: "calendar").font(.system(size: 24 * s))
                        .padding(.bottom, 2 * s)
                    Text("Today").font(.system(size: 11 * s, weight: .semibold))
                    Text("Click to see your day")
                        .font(.system(size: 9 * s))
                        .foregroundStyle(.white.opacity(0.6))
                        .lineLimit(1).minimumScaleFactor(0.7)
                }
                .foregroundStyle(.white.opacity(0.8))
                .padding(.horizontal, 6 * s)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.white.opacity(0.07))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Calendar")
            .accessibilityHint("Shows today's events")
        case .loading:
            ProgressView().controlSize(.small).colorScheme(.dark).scaleEffect(s)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.white.opacity(0.07))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Loading today's events")
        case .today(let items):
            month(items)
        case .denied:
            deniedTile
        }
    }

    /// The month as a grid of days, today filled in, and a line for the next event today.
    /// The clock ticks once a minute so the day and the next event stay current.
    private func month(_ items: [CalendarItem]) -> some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let now = context.date
            let grid = CalendarMonth(containing: now)
            VStack(spacing: 3 * s) {
                Text(now, format: .dateTime.month(.wide).year())
                    .font(.system(size: 11 * s, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .lineLimit(1).minimumScaleFactor(0.7)
                    .accessibilityAddTraits(.isHeader)
                HStack(spacing: 0) {
                    ForEach(Array(grid.weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                        Text(symbol)
                            .frame(maxWidth: .infinity)
                    }
                }
                .font(.system(size: 8 * s, weight: .medium))
                .foregroundStyle(.white.opacity(0.5))
                .accessibilityHidden(true)
                VStack(spacing: 0) {
                    ForEach(Array(grid.weeks.enumerated()), id: \.offset) { _, week in
                        HStack(spacing: 0) {
                            ForEach(Array(week.enumerated()), id: \.offset) { _, day in
                                dayCell(day)
                            }
                        }
                        .frame(maxHeight: .infinity)
                    }
                }
                .frame(maxHeight: .infinity)
                footer(items, now: now)
            }
            .padding(.horizontal, 8 * s)
            .padding(.vertical, 6 * s)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.white.opacity(0.07))
            // A tap gesture, not a Button, so nothing else on the tile competes with it.
            .contentShape(Rectangle())
            .onTapGesture(perform: onTap)
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Calendar, \(now.formatted(.dateTime.month(.wide).year()))")
            .accessibilityHint("Hides the calendar")
        }
    }

    private func dayCell(_ day: CalendarMonth.Day?) -> some View {
        let isToday = day?.isToday == true
        return ZStack {
            if isToday {
                Circle().fill(.white.opacity(0.9))
                    .frame(width: 14 * s, height: 14 * s)
            }
            Text(day.map { "\($0.number)" } ?? "")
                .font(.system(size: 8.5 * s, weight: isToday ? .bold : .regular))
                .monospacedDigit()
                .foregroundStyle(isToday ? Color.black : .white.opacity(0.85))
                .lineLimit(1).minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityHidden(true)
    }

    /// The next event today (or what is left of today), with its calendar's color.
    @ViewBuilder
    private func footer(_ items: [CalendarItem], now: Date) -> some View {
        if items.isEmpty {
            Text("Nothing today")
                .font(.system(size: 9 * s))
                .foregroundStyle(.white.opacity(0.6))
                .lineLimit(1).minimumScaleFactor(0.7)
        } else if let next = items.first(where: { !CalendarItems.hasEnded($0, now: now) }) {
            let time = next.isAllDay ? "All day" : next.start.formatted(date: .omitted, time: .shortened)
            HStack(spacing: 4 * s) {
                Circle().fill(dot(next.colorHex))
                    .frame(width: 5 * s, height: 5 * s)
                Text("\(time)  \(next.title)")
                    .font(.system(size: 9 * s, weight: .medium))
                    .foregroundStyle(.white.opacity(0.85))
                    .lineLimit(1).truncationMode(.tail)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Next: \(next.title), \(time)")
        } else {
            Text("No more events today")
                .font(.system(size: 9 * s))
                .foregroundStyle(.white.opacity(0.6))
                .lineLimit(1).minimumScaleFactor(0.7)
        }
    }

    /// The calendar's color; gray in Black and white.
    private func dot(_ hex: String) -> Color {
        guard showsColor else { return .white.opacity(0.6) }
        return Color(hex: hex) ?? .gray
    }

    /// A click anywhere on the tile goes back to rest; the button sits on top of it, so the
    /// two buttons are siblings, never nested.
    private var deniedTile: some View {
        ZStack {
            Button(action: onTap) {
                Color.white.opacity(0.07)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("No calendar access")
            .accessibilityHint("Goes back")
            VStack(spacing: 8 * s) {
                Text("No calendar access")
                    .font(.system(size: 10 * s))
                    .foregroundStyle(.white.opacity(0.75))
                    .multilineTextAlignment(.center)
                    .lineLimit(2).minimumScaleFactor(0.8)
                    .padding(.horizontal, 4 * s)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                Button(action: openCalendarSettings) {
                    Text("Calendar settings")
                        .font(.system(size: 10 * s, weight: .semibold))
                        .lineLimit(1).minimumScaleFactor(0.7)
                        .padding(.horizontal, 8 * s).padding(.vertical, 4 * s)
                        .background(.white.opacity(0.18), in: Capsule())
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Open calendar settings in System Settings")
            }
        }
    }
}

private extension Color {
    /// "#RRGGBB" in sRGB, or nil when it is not that.
    init?(hex: String) {
        var text = hex
        if text.hasPrefix("#") { text.removeFirst() }
        guard text.count == 6, let value = Int(text, radix: 16) else { return nil }
        self.init(.sRGB,
                  red: Double((value >> 16) & 0xFF) / 255,
                  green: Double((value >> 8) & 0xFF) / 255,
                  blue: Double(value & 0xFF) / 255)
    }
}
