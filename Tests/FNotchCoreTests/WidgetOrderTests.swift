import Foundation
import Testing
@testable import FNotchCore

/// A throwaway defaults domain, so tests never touch the user's real defaults.
private func scratchDefaults() -> UserDefaults {
    let name = "FNotchTests.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return defaults
}

@Test func theDefaultOrderIsTheCaseOrder() {
    #expect(Settings().widgetOrder == Widget.allCases)
    #expect(Settings(loadingFrom: scratchDefaults()).widgetOrder == Widget.allCases)
}

@Test func aChosenOrderIsRememberedByTheNextLaunch() {
    let defaults = scratchDefaults()
    var settings = Settings(loadingFrom: defaults)
    settings.widgetOrder = [.pomodoro, .clipboardNotes, .mirror, .calendar]
    settings.save(to: defaults)
    #expect(Settings(loadingFrom: defaults).widgetOrder == [.pomodoro, .clipboardNotes, .mirror, .calendar])
}

@Test func aSavedOrderMissingAWidgetAddsItAtTheEnd() {
    let defaults = scratchDefaults()
    defaults.set(["calendar", "mirror"], forKey: "widgetOrder")
    #expect(Settings(loadingFrom: defaults).widgetOrder == [.calendar, .mirror, .pomodoro, .clipboardNotes])
}

@Test func unknownAndRepeatedNamesInASavedOrderAreDropped() {
    let defaults = scratchDefaults()
    defaults.set(["pomodoro", "weather", "pomodoro", "mirror"], forKey: "widgetOrder")
    #expect(Settings(loadingFrom: defaults).widgetOrder == [.pomodoro, .mirror, .calendar, .clipboardNotes])
}

@Test func anUnreadableSavedOrderFallsBackToTheDefault() {
    let defaults = scratchDefaults()
    defaults.set("not a list", forKey: "widgetOrder")
    #expect(Settings(loadingFrom: defaults).widgetOrder == Widget.allCases)
}

@Test func movingAWidgetSwapsItWithItsNeighbour() {
    let order: [Widget] = [.mirror, .calendar, .pomodoro, .clipboardNotes]
    #expect(Widget.moving(.calendar, by: 1, in: order) == [.mirror, .pomodoro, .calendar, .clipboardNotes])
    #expect(Widget.moving(.calendar, by: -1, in: order) == [.calendar, .mirror, .pomodoro, .clipboardNotes])
    #expect(Widget.moving(.clipboardNotes, by: -2, in: order) == [.mirror, .clipboardNotes, .calendar, .pomodoro])
}

@Test func movingPastAnEndChangesNothing() {
    let order = Widget.allCases
    #expect(Widget.moving(.mirror, by: -1, in: order) == order)
    #expect(Widget.moving(.clipboardNotes, by: 1, in: order) == order)
}

@Test func movingAWidgetThatIsNotListedChangesNothing() {
    let order: [Widget] = [.mirror, .calendar]
    #expect(Widget.moving(.pomodoro, by: 1, in: order) == order)
}

@Test func everyWidgetHasATitleForSettings() {
    #expect(Widget.allCases.map(\.title) == ["Mirror", "Calendar", "Pomodoro", "Clipboard notes"])
}
