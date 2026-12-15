import Testing
@testable import FNotchCore

/// Opens a Panel behavior the way the pointer does: hover, then wait out the open delay.
private func openedBehavior() -> PanelBehavior {
    var behavior = PanelBehavior()
    behavior.pointer(overPanel: true, at: 0)
    behavior.time(passesTo: 1)
    return behavior
}

@Test func thePanelStartsOnHome() {
    #expect(PanelBehavior().section == .home)
    #expect(PanelSection.allCases == [.home, .airDrop, .localSend])
}

@Test func theNavbarShowsTheChosenSectionWhileOpen() {
    var behavior = openedBehavior()
    behavior.show(.airDrop)
    #expect(behavior.section == .airDrop)
    behavior.show(.home)
    #expect(behavior.section == .home)
}

@Test func aSectionCannotBeShownWhileThePanelIsClosed() {
    var behavior = PanelBehavior()
    behavior.show(.airDrop)
    #expect(behavior.section == .home)
}

@Test func theSectionIsKeptWhenThePanelClosesAndReopens() {
    var behavior = openedBehavior()
    behavior.show(.localSend)
    behavior.pointer(overPanel: false, at: 2)
    behavior.time(passesTo: 3)
    #expect(behavior.isOpen == false)
    behavior.pointer(overPanel: true, at: 4)
    behavior.time(passesTo: 5)
    #expect(behavior.isOpen)
    #expect(behavior.section == .localSend)
}

@Test func sectionsHaveTitlesForTheNavbar() {
    #expect(PanelSection.home.title == "Home")
    #expect(PanelSection.airDrop.title == "AirDrop")
    #expect(PanelSection.localSend.title == "LocalSend")
}
