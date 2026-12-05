import EventKit
import FNotchCore
import Foundation

/// Today's events behind the Calendar widget. Read-only: it never writes to a calendar.
/// Creating one touches nothing: permission is asked for only by `tap()`, events are read only
/// after `tap()` or `panelOpened()`, and `stop()` always wins over an answer that has not arrived.
@MainActor @Observable
final class CalendarService {
    private(set) var display = CalendarDisplay.rest

    @ObservationIgnored private lazy var store = EKEventStore()
    /// Raised by every stop; a permission answer only counts while its number is the latest.
    @ObservationIgnored private var generation = 0
    @ObservationIgnored private var observer: (any NSObjectProtocol)?

    /// A click on the column: rest asks for access (once) and loads; the denied tile goes back
    /// to rest; the loaded list (even an empty one) goes back to rest; a loading column ignores it.
    func tap() {
        switch display {
        case .rest:
            switch EKEventStore.authorizationStatus(for: .event) {
            case .fullAccess:
                load()
            case .denied, .restricted:
                display = .denied
            default:
                requestAccess()
            }
        case .denied:
            display = .rest
        case .today:
            stop()
        case .loading:
            break
        }
    }

    /// The Panel opened with the widget added: if the user already allowed access, load now.
    /// Never asks for permission.
    func panelOpened() {
        guard display == .rest, EKEventStore.authorizationStatus(for: .event) == .fullAccess else { return }
        load()
    }

    /// Stops watching, forgets everything and goes back to rest.
    func stop() {
        generation += 1
        if let observer { NotificationCenter.default.removeObserver(observer) }
        observer = nil
        display = .rest
    }

    private func requestAccess() {
        generation += 1
        let mine = generation
        display = .loading
        Task {
            let granted = (try? await store.requestFullAccessToEvents()) ?? false
            guard mine == generation else { return }
            if granted { load() } else { display = .denied }
        }
    }

    private func load() {
        if observer == nil {
            observer = NotificationCenter.default.addObserver(
                forName: .EKEventStoreChanged, object: store, queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated { self?.refresh() }
            }
        }
        display = .today(readToday())
    }

    /// The calendars changed while the Panel is open and loaded.
    private func refresh() {
        guard case .today = display else { return }
        if EKEventStore.authorizationStatus(for: .event) == .fullAccess {
            display = .today(readToday())
        } else {
            stop()
            display = .denied
        }
    }

    private func readToday() -> [CalendarItem] {
        let now = Date()
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: now)
        guard let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay) else { return [] }
        let predicate = store.predicateForEvents(withStart: startOfDay, end: endOfDay, calendars: nil)
        let items = store.events(matching: predicate).map(Self.item)
        return CalendarItems.today(items, now: now, calendar: calendar)
    }

    private static func item(_ event: EKEvent) -> CalendarItem {
        // A repeating event keeps one identifier across its occurrences, so the start is part of the ID.
        // `calendarItemIdentifier` is never nil and differs for the same event in two calendars.
        let id = "\(event.calendarItemIdentifier)@\(event.startDate.timeIntervalSince1970)"
        return CalendarItem(id: id, title: event.title ?? "Untitled",
                            start: event.startDate, end: event.endDate,
                            isAllDay: event.isAllDay, colorHex: colorHex(of: event.calendar))
    }

    private static func colorHex(of calendar: EKCalendar?) -> String {
        let gray = "#8E8E93"
        guard let cgColor = calendar?.cgColor,
              let space = CGColorSpace(name: CGColorSpace.sRGB),
              let srgb = cgColor.converted(to: space, intent: .defaultIntent, options: nil),
              let c = srgb.components, c.count >= 3 else { return gray }
        return CalendarItems.hex(red: c[0], green: c[1], blue: c[2])
    }
}
