#if DEBUG
import AppKit
import FNotchCore
import SwiftUI

// Xcode Previews with made-up data. Nothing here is in a release build.

@MainActor
private func openPanel(_ style: Style, _ content: PanelContent = .idle,
                       idle: IdleChoice = .clockAndWave,
                       size: PanelSize = .small,
                       resumable: LastSong? = nil, resumableArtwork: NSImage? = nil,
                       resuming: Bool = false,
                       mirror: Bool = false,
                       calendar: Bool = false,
                       pomodoro: Bool = false) -> some View {
    let model = PanelModel()
    model.isOpen = true
    model.notchSize = CGSize(width: 185, height: 32)
    model.panelSize = size
    model.mirrorOn = mirror
    model.calendarOn = calendar
    model.pomodoroOn = pomodoro
    var widgets = Set<Widget>()
    if mirror { widgets.insert(.mirror) }
    if calendar { widgets.insert(.calendar) }
    if pomodoro { widgets.insert(.pomodoro) }
    model.openSize = size.openSize(widgets: widgets)
    model.style = style
    model.idle = idle
    model.content = content
    // The same rule the app uses, so a clock-only Idle view offers no song.
    var behavior = PanelBehavior(idle: idle)
    behavior.lastSong = resumable
    model.resumableSong = behavior.resumableSong
    model.resumableArtwork = resumableArtwork
    model.isResuming = resuming
    return PanelView(model: model)
        .frame(width: model.openSize.width, height: model.openSize.height)
        // Something behind the Panel, so Translucent can be told apart.
        .padding(40)
        .background(LinearGradient(colors: [.orange, .blue], startPoint: .leading, endPoint: .trailing))
}

@MainActor
private func besideNotch(_ style: Style) -> some View {
    let model = PanelModel()
    model.notchSize = CGSize(width: 185, height: 32)
    model.style = style
    model.showsBesideNotch = true
    model.isPlaying = true
    return PanelView(model: model).frame(width: 440, height: 80).background(.gray)
}

/// The column alone at its real size, so the text can be checked against its width.
@MainActor
private func mirrorColumn(_ display: MirrorDisplay, _ size: PanelSize) -> some View {
    MirrorColumn(display: display)
        .environment(\.panelScale, size.scale)
        .frame(width: size.mirrorWidth, height: size.size.height - 32)
        .background(.black)
}

/// The Calendar column alone at its real size, so the text can be checked against its width.
@MainActor
private func calendarColumn(_ display: CalendarDisplay, _ size: PanelSize,
                            showsColor: Bool = true) -> some View {
    CalendarColumn(display: display, showsColor: showsColor)
        .environment(\.panelScale, size.scale)
        .frame(width: size.calendarWidth, height: size.size.height - 32)
        .background(.black)
}

/// The Calendar column inside a Translucent Panel, at the given size.
@MainActor
private func calendarPanel(_ display: CalendarDisplay, _ size: PanelSize) -> some View {
    HStack(spacing: 0) {
        Rectangle().fill(.white.opacity(0.12)).frame(width: 1).padding(.vertical, 12 * size.scale)
        CalendarColumn(display: display).frame(width: size.calendarWidth - 1)
    }
    .environment(\.panelScale, size.scale)
    .frame(width: size.calendarWidth, height: size.size.height - 32)
    .background(.black.opacity(0.55))
    .padding(40)
    .background(LinearGradient(colors: [.orange, .blue], startPoint: .leading, endPoint: .trailing))
}

/// The Pomodoro column inside a Translucent Panel, at the given size.
@MainActor
private func pomodoroPanel(_ display: PomodoroDisplay, _ size: PanelSize,
                           showsColor: Bool = true) -> some View {
    HStack(spacing: 0) {
        Rectangle().fill(.white.opacity(0.12)).frame(width: 1).padding(.vertical, 12 * size.scale)
        PomodoroColumn(display: display, showsColor: showsColor).frame(width: size.pomodoroWidth - 1)
    }
    .environment(\.panelScale, size.scale)
    .frame(width: size.pomodoroWidth, height: size.size.height - 32)
    .background(.black.opacity(0.55))
    .padding(40)
    .background(LinearGradient(colors: [.orange, .blue], startPoint: .leading, endPoint: .trailing))
}

private let madeUpDay = Calendar.current.startOfDay(for: .now)
private func madeUpItem(_ id: String, _ title: String, hour: Double, hours: Double = 1,
                        allDay: Bool = false, color: String = "#FF3B30") -> CalendarItem {
    let start = madeUpDay.addingTimeInterval(hour * 3600)
    return CalendarItem(id: id, title: title, start: start, end: start.addingTimeInterval(hours * 3600),
                        isAllDay: allDay, colorHex: color)
}
/// Mixed: all-day, ended (early morning), upcoming (late evening), and a long title.
private let madeUpDayItems = [
    madeUpItem("a", "Made Up Holiday", hour: 0, hours: 24, allDay: true, color: "#34C759"),
    madeUpItem("b", "Made Up Stand-up", hour: 0.1, hours: 0.2, color: "#007AFF"),
    madeUpItem("c", "Made Up Breakfast", hour: 0.3, hours: 0.2, color: "#FF9500"),
    madeUpItem("d", "Made Up Meeting With A Very Long Title That Truncates", hour: 23, hours: 0.5,
               color: "#AF52DE"),
    madeUpItem("e", "Made Up Dinner", hour: 23.5, hours: 0.4, color: "#FF3B30"),
]

private let song = PanelContent.nowPlaying(NowPlaying(title: "Made Up Song", artist: "Made Up Band"))
private let longSong = PanelContent.nowPlaying(
    NowPlaying(title: "A Very Long Made Up Song Title That Needs Two Whole Lines", artist: nil))

#Preview("Idle, Solid") { openPanel(.solid) }
#Preview("Idle, Translucent") { openPanel(.translucent) }
#Preview("Idle, Black and white") { openPanel(.blackAndWhite) }
#Preview("Idle, clock only") { openPanel(.solid, idle: .clockOnly) }
#Preview("Idle, wave only") { openPanel(.solid, idle: .waveOnly) }
private let lastSong = LastSong(title: "Made Up Song", artist: "Made Up Band")
private let longLastSong = LastSong(title: "A Very Long Made Up Song Title That Needs To Truncate",
                                    artist: "Made Up Band Featuring Another Made Up Band")
/// A small generated cover, so the preview shows art without a file.
private let madeUpCover = NSImage(size: NSSize(width: 144, height: 144), flipped: false) { rect in
    NSGradient(colors: [.systemPink, .systemIndigo])?.draw(in: rect, angle: 45)
    return true
}

#Preview("Idle, last song") { openPanel(.solid, resumable: lastSong) }
#Preview("Idle, last song, with artwork") {
    openPanel(.solid, resumable: lastSong, resumableArtwork: madeUpCover)
}
#Preview("Idle, last song, clock only") { openPanel(.solid, idle: .clockOnly, resumable: lastSong) }
#Preview("Idle, last song, long title") { openPanel(.solid, resumable: longLastSong) }
#Preview("Idle, last song, 12-hour clock") {
    openPanel(.solid, resumable: lastSong).environment(\.locale, Locale(identifier: "en_US"))
}
#Preview("Idle, last song, resuming") { openPanel(.solid, resumable: lastSong, resuming: true) }
#Preview("Idle, last song, long title, smallest Panel") {
    openPanel(.solid, size: .small, resumable: longLastSong)
}
#Preview("Idle, wave only, last song") { openPanel(.blackAndWhite, idle: .waveOnly, resumable: lastSong) }
#Preview("Player") { openPanel(.solid, song) }
#Preview("Player, paused") {
    openPanel(.solid, .nowPlaying(NowPlaying(title: "Made Up Song", artist: "Made Up Band", isPlaying: false)))
}
#Preview("Player, with clock, 12-hour") {
    openPanel(.solid, song).environment(\.locale, Locale(identifier: "en_US"))
}
#Preview("Player, long title, no artist") { openPanel(.solid, longSong) }
#Preview("Player, Small") { openPanel(.solid, longSong, size: .small) }
#Preview("Player, Medium") { openPanel(.solid, longSong, size: .medium) }
#Preview("Mirror, Idle, Small") { openPanel(.solid, mirror: true) }
#Preview("Mirror, Idle, Medium") { openPanel(.solid, size: .medium, mirror: true) }
#Preview("Mirror, Idle, Translucent") { openPanel(.translucent, mirror: true) }
#Preview("Mirror, player, Small") { openPanel(.solid, longSong, size: .small, mirror: true) }
#Preview("Mirror, player, Medium") { openPanel(.solid, longSong, size: .medium, mirror: true) }
#Preview("Mirror, player, Translucent") { openPanel(.translucent, song, mirror: true) }
#Preview("Mirror column") {
    HStack(spacing: 0) {
        ForEach([MirrorDisplay.rest, .starting, .running, .denied, .unavailable], id: \.self) { display in
            MirrorColumn(display: display).frame(width: 130, height: 122)
        }
    }
    .background(.black)
}
#Preview("Mirror denied, Small") { mirrorColumn(.denied, .small) }
#Preview("Mirror denied, Medium") { mirrorColumn(.denied, .medium) }
#Preview("Mirror unavailable, Small") { mirrorColumn(.unavailable, .small) }
#Preview("Mirror unavailable, Medium") { mirrorColumn(.unavailable, .medium) }
#Preview("Calendar column") {
    HStack(spacing: 0) {
        CalendarColumn(display: .rest).frame(width: 170, height: 122)
        CalendarColumn(display: .loading).frame(width: 170, height: 122)
        CalendarColumn(display: .today(madeUpDayItems)).frame(width: 170, height: 122)
        CalendarColumn(display: .today([])).frame(width: 170, height: 122)
        CalendarColumn(display: .denied).frame(width: 170, height: 122)
    }
    .background(.black)
}
#Preview("Calendar rest, Small, Translucent") { calendarPanel(.rest, .small) }
#Preview("Calendar rest, Medium, Translucent") { calendarPanel(.rest, .medium) }
#Preview("Calendar loading, Small, Translucent") { calendarPanel(.loading, .small) }
#Preview("Calendar loading, Medium, Translucent") { calendarPanel(.loading, .medium) }
#Preview("Calendar list, Small, Translucent") { calendarPanel(.today(madeUpDayItems), .small) }
#Preview("Calendar list, Medium, Translucent") { calendarPanel(.today(madeUpDayItems), .medium) }
#Preview("Calendar list, Black and white") { calendarColumn(.today(madeUpDayItems), .small, showsColor: false) }
#Preview("Calendar empty, Small, Translucent") { calendarPanel(.today([]), .small) }
#Preview("Calendar empty, Medium, Translucent") { calendarPanel(.today([]), .medium) }
#Preview("Calendar denied, Small, Translucent") { calendarPanel(.denied, .small) }
#Preview("Calendar denied, Medium, Translucent") { calendarPanel(.denied, .medium) }
#Preview("Calendar, Idle, Translucent") { openPanel(.translucent, calendar: true) }
#Preview("Calendar, player, Medium") { openPanel(.solid, longSong, size: .medium, calendar: true) }
#Preview("Mirror and Calendar, Idle, Small, Translucent") {
    openPanel(.translucent, mirror: true, calendar: true)
}
#Preview("Mirror and Calendar, player, Medium") {
    openPanel(.solid, longSong, size: .medium, mirror: true, calendar: true)
}
#Preview("Pomodoro focus ready, Small, Translucent") { pomodoroPanel(PomodoroDisplay(phase: .focus, run: .ready), .small) }
#Preview("Pomodoro focus ready, Medium, Translucent") { pomodoroPanel(PomodoroDisplay(phase: .focus, run: .ready), .medium) }
#Preview("Pomodoro focus running, Small, Translucent") { pomodoroPanel(PomodoroDisplay(phase: .focus, run: .running(endsAt: .now.addingTimeInterval(1450))), .small) }
#Preview("Pomodoro focus running, Medium, Translucent") { pomodoroPanel(PomodoroDisplay(phase: .focus, run: .running(endsAt: .now.addingTimeInterval(1450))), .medium) }
#Preview("Pomodoro focus paused, Small, Translucent") { pomodoroPanel(PomodoroDisplay(phase: .focus, run: .paused(remaining: 600)), .small) }
#Preview("Pomodoro focus paused, Medium, Translucent") { pomodoroPanel(PomodoroDisplay(phase: .focus, run: .paused(remaining: 600)), .medium) }
#Preview("Pomodoro break ready, Small, Translucent") { pomodoroPanel(PomodoroDisplay(phase: .breakTime, run: .ready), .small) }
#Preview("Pomodoro break ready, Medium, Translucent") { pomodoroPanel(PomodoroDisplay(phase: .breakTime, run: .ready), .medium) }
#Preview("Pomodoro break running, Small, Translucent") { pomodoroPanel(PomodoroDisplay(phase: .breakTime, run: .running(endsAt: .now.addingTimeInterval(200))), .small) }
#Preview("Pomodoro break running, Medium, Translucent") { pomodoroPanel(PomodoroDisplay(phase: .breakTime, run: .running(endsAt: .now.addingTimeInterval(200))), .medium) }
#Preview("Pomodoro focus running, Black and white") {
    pomodoroPanel(PomodoroDisplay(phase: .focus, run: .running(endsAt: .now.addingTimeInterval(1450))), .small, showsColor: false)
}
#Preview("Pomodoro column") {
    HStack(spacing: 0) {
        PomodoroColumn(display: PomodoroDisplay()).frame(width: 120, height: 122)
        PomodoroColumn(display: PomodoroDisplay(phase: .focus, run: .running(endsAt: .now.addingTimeInterval(1450))))
            .frame(width: 120, height: 122)
        PomodoroColumn(display: PomodoroDisplay(phase: .focus, run: .paused(remaining: 600)))
            .frame(width: 120, height: 122)
        PomodoroColumn(display: PomodoroDisplay(phase: .breakTime, run: .ready)).frame(width: 120, height: 122)
        PomodoroColumn(display: PomodoroDisplay(phase: .breakTime, run: .running(endsAt: .now.addingTimeInterval(200))))
            .frame(width: 120, height: 122)
    }
    .background(.black)
}
#Preview("Mirror, Calendar and Pomodoro, Idle, Small, Translucent") {
    openPanel(.translucent, mirror: true, calendar: true, pomodoro: true)
}
/// The Clipboard notes column inside a Translucent Panel, at the given size. Uses made-up notes,
/// not the saved ones.
@MainActor
private func clipboardPanel(_ notes: [String], _ size: PanelSize) -> some View {
    HStack(spacing: 0) {
        Rectangle().fill(.white.opacity(0.12)).frame(width: 1).padding(.vertical, 12 * size.scale)
        ClipboardNotesColumn(notes: notes).frame(width: size.clipboardWidth - 1)
    }
    .environment(\.panelScale, size.scale)
    .frame(width: size.clipboardWidth, height: size.size.height - 32)
    .background(.black.opacity(0.55))
    .padding(40)
    .background(LinearGradient(colors: [.orange, .blue], startPoint: .leading, endPoint: .trailing))
}

private let madeUpNotes = [
    "https://developer.apple.com/documentation/swiftui",
    "Call Sam about the invoice before Friday",
    "ISBN 978-0-13-468599-1",
    "A note long enough to wrap onto a second line in the column",
]

#Preview("Clipboard notes empty, Small, Translucent") { clipboardPanel([], .small) }
#Preview("Clipboard notes list, Small, Translucent") { clipboardPanel(madeUpNotes, .small) }
#Preview("Clipboard notes list, Medium, Translucent") { clipboardPanel(madeUpNotes, .medium) }
#Preview("Clipboard notes column, Black and white") {
    ClipboardNotesColumn(notes: madeUpNotes).frame(width: 150, height: 122).background(.black)
}
#Preview("Settings") { SettingsView() }
#Preview("Beside the Notch") { besideNotch(.solid) }
#endif
