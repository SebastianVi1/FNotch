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
            if items.isEmpty {
                Button(action: onTap) {
                    Text("Nothing today")
                        .font(.system(size: 10 * s))
                        .foregroundStyle(.white.opacity(0.75))
                        .multilineTextAlignment(.center)
                        .lineLimit(2).minimumScaleFactor(0.8)
                        .padding(.horizontal, 4 * s)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(.white.opacity(0.07))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Nothing today")
                .accessibilityHint("Hides today's events")
            } else {
                list(items)
            }
        case .denied:
            deniedTile
        }
    }

    /// Today's date, then the events. The clock ticks once a minute so ended ones dim.
    private func list(_ items: [CalendarItem]) -> some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let now = context.date
            VStack(alignment: .leading, spacing: 0) {
                Text(now, format: .dateTime.weekday(.abbreviated).day())
                    .font(.system(size: 11 * s, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .lineLimit(1)
                    .padding(.horizontal, 10 * s)
                    .padding(.top, 8 * s)
                    .padding(.bottom, 4 * s)
                    .accessibilityAddTraits(.isHeader)
                ScrollView(.vertical) {
                    VStack(alignment: .leading, spacing: 5 * s) {
                        ForEach(items) { item in
                            row(item, ended: CalendarItems.hasEnded(item, now: now))
                        }
                    }
                    .padding(.horizontal, 10 * s)
                    .padding(.bottom, 8 * s)
                }
                .scrollIndicators(.hidden)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(.white.opacity(0.07))
            // A tap gesture, not a Button, so the ScrollView keeps its scrolling.
            .contentShape(Rectangle())
            .onTapGesture(perform: onTap)
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Calendar, today")
            .accessibilityHint("Hides today's events")
        }
    }

    private func row(_ item: CalendarItem, ended: Bool) -> some View {
        let time = item.isAllDay ? "All day" : item.start.formatted(date: .omitted, time: .shortened)
        return HStack(spacing: 5 * s) {
            Circle().fill(dot(item.colorHex))
                .frame(width: 6 * s, height: 6 * s)
            Text(time)
                .font(.system(size: 9 * s))
                .monospacedDigit()
                .foregroundStyle(.white.opacity(0.6))
                .lineLimit(1).minimumScaleFactor(0.8)
                .frame(width: 42 * s, alignment: .leading)
            Text(item.title)
                .font(.system(size: 10 * s, weight: .medium))
                .foregroundStyle(.white)
                .lineLimit(1).truncationMode(.tail)
            Spacer(minLength: 0)
        }
        .opacity(ended ? 0.4 : 1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(item.title), \(time)\(ended ? ", ended" : "")")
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
