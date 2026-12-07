import Foundation
import Testing
@testable import FNotchCore

private func scratchDefaults() -> UserDefaults {
    let name = "FNotchTests.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return defaults
}

private var utc: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}

/// 2026-03-10 at the given hour, UTC.
private func at(_ hour: Double, day: Int = 10) -> Date {
    utc.date(from: DateComponents(year: 2026, month: 3, day: day))!.addingTimeInterval(hour * 3600)
}

private func item(_ title: String, from start: Date, to end: Date, allDay: Bool = false, id: String? = nil) -> CalendarItem {
    CalendarItem(id: id ?? title, title: title, start: start, end: end, isAllDay: allDay, colorHex: "#FF0000")
}

// MARK: Settings

@Test func calendarIsOffWhenNothingWasChosen() {
    #expect(Settings(loadingFrom: scratchDefaults()).calendar == false)
}

@Test func calendarChoiceRoundTripsAndLeavesMirrorAlone() {
    for value in [true, false] {
        let defaults = scratchDefaults()
        var settings = Settings(loadingFrom: defaults)
        settings.calendar = value
        settings.save(to: defaults)
        let loaded = Settings(loadingFrom: defaults)
        #expect(loaded.calendar == value)
        #expect(loaded.mirror == false)
    }
}

@Test func unreadableCalendarValueGivesOff() {
    let defaults = scratchDefaults()
    defaults.set("banana", forKey: "calendar")
    #expect(Settings(loadingFrom: defaults).calendar == false)
}

// MARK: Size

@Test func openSizeAddsEachWidgetsColumn() {
    for size in PanelSize.allCases {
        #expect(size.openSize(widgets: []) == size.size)
        #expect(size.openSize(widgets: [.calendar]).width == size.size.width + size.calendarWidth)
        #expect(size.openSize(widgets: [.mirror, .calendar]).width
                == size.size.width + size.mirrorWidth + size.calendarWidth)
        #expect(size.openSize(widgets: [.calendar]).height == size.size.height)
    }
    #expect(PanelSize.small.calendarWidth == 170)
    #expect(PanelSize.medium.calendarWidth == 170 * PanelSize.medium.scale)
}

@Test func widgetsAreOrderedMirrorThenCalendar() {
    #expect(Widget.allCases.prefix(2) == [.mirror, .calendar])
}

// MARK: Behavior

@Test func calendarRunsOnlyWhileOpenAndAdded() {
    var panel = PanelBehavior()
    #expect(!panel.runsCalendar)
    panel.calendarOn = true
    #expect(!panel.runsCalendar)
    panel.pointer(overPanel: true, at: 0)
    panel.time(passesTo: 0.1)
    #expect(panel.runsCalendar)
    panel.calendarOn = false
    #expect(!panel.runsCalendar)
    panel.calendarOn = true
    panel.pointer(overPanel: false, at: 1)
    panel.time(passesTo: 1.3)
    #expect(!panel.runsCalendar)
}

// MARK: Today's items

@Test func todayKeepsOnlyItemsOverlappingTheDay() {
    let now = at(12)
    let items = [
        item("yesterday", from: at(9, day: 9), to: at(10, day: 9)),
        item("tomorrow", from: at(9, day: 11), to: at(10, day: 11)),
        item("endsAtMidnight", from: at(22, day: 9), to: at(24, day: 9)),
        item("startsAtNextMidnight", from: at(24), to: at(25)),
        item("overnight", from: at(22, day: 9), to: at(2)),
        item("spansTheDay", from: at(23, day: 9), to: at(25)),
        item("inside", from: at(9), to: at(10)),
    ]
    let titles = CalendarItems.today(items, now: now, calendar: utc).map(\.title)
    #expect(titles == ["overnight", "spansTheDay", "inside"])
}

@Test func zeroLengthItemBelongsToItsStartDay() {
    let items = [item("now", from: at(9), to: at(9)), item("other", from: at(9, day: 11), to: at(9, day: 11))]
    #expect(CalendarItems.today(items, now: at(1), calendar: utc).map(\.title) == ["now"])
}

@Test func todayOrdersAllDayFirstThenStartThenTitle() {
    let items = [
        item("late", from: at(15), to: at(16)),
        item("b", from: at(9), to: at(10)),
        item("A", from: at(9), to: at(10)),
        item("holiday", from: at(0), to: at(24), allDay: true),
        item("early", from: at(7), to: at(8)),
        item("birthday", from: at(0), to: at(24), allDay: true),
    ]
    let titles = CalendarItems.today(items, now: at(12), calendar: utc).map(\.title)
    #expect(titles == ["birthday", "holiday", "early", "A", "b", "late"])
}

@Test func todayOfNothingIsNothing() {
    #expect(CalendarItems.today([], now: at(12), calendar: utc).isEmpty)
}

@Test func hasEndedFollowsTheEndTimeAndIgnoresAllDay() {
    let meeting = item("m", from: at(9), to: at(10))
    #expect(!CalendarItems.hasEnded(meeting, now: at(9.5)))
    #expect(CalendarItems.hasEnded(meeting, now: at(10)))
    #expect(CalendarItems.hasEnded(meeting, now: at(11)))
    let allDay = item("d", from: at(0), to: at(24), allDay: true)
    #expect(!CalendarItems.hasEnded(allDay, now: at(23.9)))
    // Even a late "end" never counts as ended for an all-day item.
    #expect(!CalendarItems.hasEnded(item("d2", from: at(0), to: at(1), allDay: true), now: at(12)))
}

@Test func hexFormatsAndClamps() {
    #expect(CalendarItems.hex(red: 1, green: 0, blue: 0) == "#FF0000")
    #expect(CalendarItems.hex(red: 0, green: 0.5, blue: 1) == "#0080FF")
    #expect(CalendarItems.hex(red: 2, green: -1, blue: 0) == "#FF0000")
}

// MARK: Gaps: settings, size, behavior

@Test func savedSettingsWithoutTheCalendarKeyDecodeToOffAndKeepTheRest() {
    let defaults = scratchDefaults()
    defaults.set(true, forKey: "mirror")
    defaults.set("medium", forKey: "panelSize")
    let loaded = Settings(loadingFrom: defaults)
    #expect(loaded.calendar == false)
    #expect(loaded.mirror == true)
    #expect(loaded.panelSize == .medium)
}

@Test func calendarIsSavedUnderTheCalendarKey() {
    let defaults = scratchDefaults()
    var settings = Settings()
    settings.calendar = true
    settings.save(to: defaults)
    #expect(defaults.object(forKey: "calendar") as? Bool == true)
    #expect(Settings().calendar == false)
}

@Test func mirrorOnlyWidthMatchesTheOldMirrorSize() {
    for size in PanelSize.allCases {
        #expect(size.openSize(widgets: [.mirror]) == CGSize(width: size.size.width + size.mirrorWidth, height: size.size.height))
        #expect(size.openSize(widgets: [.mirror]).width == size.size.width + 130 * size.scale)
        #expect(size.openSize(widgets: [.mirror, .calendar]).height == size.size.height)
    }
}

@Test func calendarWidthGrowsWithThePanelSize() {
    let small = PanelSize.small
    let medium = PanelSize.medium
    #expect(small.openSize(widgets: [.calendar]).width == small.size.width + 170)
    #expect(medium.openSize(widgets: [.calendar]).width == medium.size.width + 170 * medium.scale)
    #expect(medium.openSize(widgets: [.mirror, .calendar]).width
            == medium.size.width + 130 * medium.scale + 170 * medium.scale)
    #expect(medium.calendarWidth > small.calendarWidth)
}

@Test func calendarRunsOnlyAfterTheOpenDelayAndStopsOnReset() {
    var panel = PanelBehavior()
    panel.calendarOn = true
    panel.pointer(overPanel: true, at: 0)
    #expect(!panel.runsCalendar)       // not open yet
    panel.time(passesTo: 0.1)
    #expect(panel.runsCalendar)
    panel.reset()
    #expect(!panel.runsCalendar)
    #expect(panel.calendarOn)          // the setting itself is untouched by closing
}

@Test func calendarRunsWhileHeldOpenAndAddedAndIsIndependentOfTheMirror() {
    var panel = PanelBehavior()
    panel.calendarOn = true
    panel.heldOpen = true
    #expect(panel.runsCalendar)
    #expect(!panel.mirrorOn)
    panel.mirrorOn = true
    panel.mirrorOn = false
    #expect(panel.runsCalendar)
}

@Test func addingTheCalendarDoesNotLetTheMirrorShow() {
    var panel = PanelBehavior()
    panel.calendarOn = true
    panel.heldOpen = true
    panel.toggleMirror()
    #expect(!panel.showsMirror)
}

// MARK: Gaps: today's items

@Test func multiDayAllDayItemShowsOnEveryDayItCovers() {
    let trip = item("trip", from: at(0, day: 8), to: at(24, day: 12), allDay: true)
    for day in 8...12 {
        #expect(CalendarItems.today([trip], now: at(15, day: day), calendar: utc).map(\.title) == ["trip"])
    }
    #expect(CalendarItems.today([trip], now: at(15, day: 7), calendar: utc).isEmpty)
    #expect(CalendarItems.today([trip], now: at(15, day: 13), calendar: utc).isEmpty)
}

@Test func allDayItemOfYesterdayAndTomorrowAreLeftOut() {
    let items = [
        item("y", from: at(0, day: 9), to: at(24, day: 9), allDay: true),
        item("t", from: at(0, day: 11), to: at(24, day: 11), allDay: true),
        item("now", from: at(0), to: at(24), allDay: true),
    ]
    #expect(CalendarItems.today(items, now: at(12), calendar: utc).map(\.title) == ["now"])
}

@Test func zeroLengthItemAtStartOfDayIsKeptAndAtNextMidnightIsNot() {
    let items = [item("midnight", from: at(0), to: at(0)), item("nextMidnight", from: at(24), to: at(24))]
    #expect(CalendarItems.today(items, now: at(12), calendar: utc).map(\.title) == ["midnight"])
}

@Test func theTimeOfDayOfNowDoesNotChangeWhichItemsAreToday() {
    let items = [item("early", from: at(1), to: at(2)), item("late", from: at(23), to: at(23.5))]
    for hour in [0.0, 0.5, 12, 23.99] {
        #expect(CalendarItems.today(items, now: at(hour), calendar: utc).map(\.title) == ["early", "late"])
    }
}

@Test func allDayComesBeforeATimedItemThatStartsEarlier() {
    let items = [
        item("overnight", from: at(22, day: 9), to: at(2)),
        item("holiday", from: at(0), to: at(24), allDay: true),
    ]
    #expect(CalendarItems.today(items, now: at(12), calendar: utc).map(\.title) == ["holiday", "overnight"])
}

@Test func equalStartAndTitleOrdersByIdSoTheOrderIsStable() {
    let items = [
        item("Standup", from: at(9), to: at(10), id: "b"),
        item("Standup", from: at(9), to: at(10), id: "a"),
    ]
    #expect(CalendarItems.today(items, now: at(12), calendar: utc).map(\.id) == ["a", "b"])
    #expect(CalendarItems.today(items.reversed(), now: at(12), calendar: utc).map(\.id) == ["a", "b"])
}

@Test func todayUsesTheGivenCalendarsTimeZone() {
    var auckland = Calendar(identifier: .gregorian)
    auckland.timeZone = TimeZone(identifier: "Pacific/Auckland")!
    // 2026-03-10 in Auckland (UTC+13 in March, daylight time) starts on 2026-03-09 11:00 UTC.
    let aucklandStart = auckland.date(from: DateComponents(year: 2026, month: 3, day: 10))!
    #expect(aucklandStart == at(11, day: 9))
    let items = [
        item("justBefore", from: aucklandStart.addingTimeInterval(-3600), to: aucklandStart),
        item("first", from: aucklandStart, to: aucklandStart.addingTimeInterval(3600)),
        item("last", from: aucklandStart.addingTimeInterval(23 * 3600), to: aucklandStart.addingTimeInterval(24 * 3600)),
    ]
    let now = aucklandStart.addingTimeInterval(5 * 3600)
    #expect(CalendarItems.today(items, now: now, calendar: auckland).map(\.title) == ["first", "last"])
}

@Test func todayIsNotChangedByTheInputOrder() {
    let items = [
        item("c", from: at(15), to: at(16)),
        item("a", from: at(9), to: at(10)),
        item("d", from: at(0), to: at(24), allDay: true),
        item("b", from: at(9), to: at(11)),
    ]
    let expected = CalendarItems.today(items, now: at(12), calendar: utc)
    #expect(CalendarItems.today(items.reversed(), now: at(12), calendar: utc) == expected)
    #expect(expected.map(\.title) == ["d", "a", "b", "c"])
}

// MARK: Gaps: ended, color

@Test func hasEndedForUpcomingOngoingAndLongTimedItems() {
    let upcoming = item("up", from: at(14), to: at(15))
    #expect(!CalendarItems.hasEnded(upcoming, now: at(12)))
    #expect(!CalendarItems.hasEnded(upcoming, now: at(14)))   // ongoing from the start
    #expect(!CalendarItems.hasEnded(upcoming, now: at(14.99)))
    let overnight = item("on", from: at(22, day: 9), to: at(2))
    #expect(CalendarItems.hasEnded(overnight, now: at(3)))
    #expect(!CalendarItems.hasEnded(overnight, now: at(1)))
    // A zero-length timed item is over once its moment has come.
    #expect(CalendarItems.hasEnded(item("z", from: at(9), to: at(9)), now: at(9)))
}

@Test func hexRoundsToTheNearestByteAndPadsWithZeros() {
    #expect(CalendarItems.hex(red: 0, green: 0, blue: 0) == "#000000")
    #expect(CalendarItems.hex(red: 1, green: 1, blue: 1) == "#FFFFFF")
    #expect(CalendarItems.hex(red: 1.0 / 255, green: 10.0 / 255, blue: 0) == "#010A00")
    #expect(CalendarItems.hex(red: 0.4 / 255, green: 0.6 / 255, blue: 0) == "#000100")
    #expect(CalendarItems.hex(red: 0.2, green: 0.4, blue: 0.6) == "#336699")
}

@Test func hexClampsAtBothEnds() {
    #expect(CalendarItems.hex(red: 1.0000001, green: 255, blue: .infinity) == "#FFFFFF")
    #expect(CalendarItems.hex(red: -0.0000001, green: -255, blue: -.infinity) == "#000000")
}

@Test func hexOfNotANumberDoesNotCrashAndStaysWellFormed() {
    let hex = CalendarItems.hex(red: .nan, green: 0.5, blue: 1)
    #expect(hex.count == 7)
    #expect(hex.hasPrefix("#"))
    #expect(hex.hasSuffix("80FF"))
}

// MARK: Month grid

/// December 2026 starts on a Tuesday and ends on a Thursday.
private func december(_ day: Int, calendar: Calendar) -> Date {
    var components = DateComponents(year: 2026, month: 12, day: day, hour: 12)
    components.calendar = calendar
    return calendar.date(from: components)!
}

private func withFirstWeekday(_ weekday: Int) -> Calendar {
    var calendar = utc
    calendar.firstWeekday = weekday
    return calendar
}

@Test func monthGridStartsOnTheFirstWeekdayOfTheMonth() {
    let sunday = withFirstWeekday(1)
    let month = CalendarMonth(containing: december(7, calendar: sunday), calendar: sunday)
    #expect(month.weeks.count == 5)
    #expect(month.weeks.allSatisfy { $0.count == 7 })
    // Sunday first: two blank cells before the 1st (a Tuesday).
    #expect(month.weeks[0][0] == nil)
    #expect(month.weeks[0][1] == nil)
    #expect(month.weeks[0][2] == CalendarMonth.Day(number: 1, isToday: false))
    // The 31st is a Thursday: the last row holds 27 to 31, then two blanks.
    #expect(month.weeks[4] == [27, 28, 29, 30, 31, nil, nil].map { $0.map { CalendarMonth.Day(number: $0, isToday: false) } })
}

@Test func monthGridHonoursMondayFirst() {
    let monday = withFirstWeekday(2)
    let month = CalendarMonth(containing: december(7, calendar: monday), calendar: monday)
    // Monday first: the 1st (a Tuesday) sits in the second cell.
    #expect(month.weeks[0][0] == nil)
    #expect(month.weeks[0][1] == CalendarMonth.Day(number: 1, isToday: false))
    let symbols = Array(utc.veryShortStandaloneWeekdaySymbols)
    #expect(month.weekdaySymbols == Array(symbols[1...]) + [symbols[0]])
}

@Test func monthGridMarksOnlyToday() {
    let sunday = withFirstWeekday(1)
    let month = CalendarMonth(containing: december(7, calendar: sunday), calendar: sunday)
    let marked = month.weeks.flatMap { $0 }.compactMap { $0 }.filter(\.isToday)
    #expect(marked == [CalendarMonth.Day(number: 7, isToday: true)])
}

@Test func monthGridHasEveryDayOfAFebruaryWithItsLeapDay() {
    let sunday = withFirstWeekday(1)
    var components = DateComponents(year: 2028, month: 2, day: 15, hour: 12)
    components.calendar = sunday
    let february = sunday.date(from: components)!
    let days = CalendarMonth(containing: february, calendar: sunday).weeks.flatMap { $0 }.compactMap { $0?.number }
    #expect(days == Array(1...29))
}
