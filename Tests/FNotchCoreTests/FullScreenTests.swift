import CoreGraphics
import Foundation
import Testing
@testable import FNotchCore

private func scratchDefaults() -> UserDefaults {
    let name = "FNotchTests.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return defaults
}

private let display = CGRect(x: 0, y: 0, width: 1512, height: 982)

@Test func aWindowCoveringTheDisplayOfAnotherAppIsFullScreen() {
    let video = OnScreenWindow(ownerPID: 42, bounds: display, layer: 0)
    #expect(FullScreenRule.someOtherAppCovers(display, in: [video], ownPID: 1))
}

@Test func aWindowThatIsNotFullSizeIsNotFullScreen() {
    let window = OnScreenWindow(ownerPID: 42, bounds: CGRect(x: 100, y: 100, width: 900, height: 600), layer: 0)
    #expect(!FullScreenRule.someOtherAppCovers(display, in: [window], ownPID: 1))
}

@Test func menuBarAndDesktopLayersDoNotCount() {
    let desktop = OnScreenWindow(ownerPID: 42, bounds: display, layer: -2147483624)
    let menuBar = OnScreenWindow(ownerPID: 42, bounds: display, layer: 24)
    #expect(!FullScreenRule.someOtherAppCovers(display, in: [desktop, menuBar], ownPID: 1))
}

@Test func FNotchsOwnWindowsNeverCount() {
    let own = OnScreenWindow(ownerPID: 1, bounds: display, layer: 0)
    #expect(!FullScreenRule.someOtherAppCovers(display, in: [own], ownPID: 1))
}

@Test func aSlightlyOffWindowIsNotFullScreen() {
    let almost = OnScreenWindow(ownerPID: 42, bounds: CGRect(x: 0, y: 0, width: 1512, height: 960), layer: 0)
    #expect(!FullScreenRule.someOtherAppCovers(display, in: [almost], ownPID: 1))
}

@Test func hidingInFullScreenIsOnByDefaultAndSaved() {
    #expect(Settings().hidesInFullScreen)
    let defaults = scratchDefaults()
    var settings = Settings(loadingFrom: defaults)
    settings.hidesInFullScreen = false
    settings.save(to: defaults)
    #expect(Settings(loadingFrom: defaults).hidesInFullScreen == false)
}

@Test func aSuppressedNotchNeverOpensAndShowsNothingBeside() {
    var behavior = PanelBehavior()
    behavior.playback(NowPlaying(title: "Movie", artist: "Studio"), at: 0)
    #expect(behavior.showsBesideNotch)
    behavior.isSuppressed = true
    #expect(!behavior.showsBesideNotch)
    behavior.pointer(overPanel: true, at: 0)
    behavior.time(passesTo: 1)
    #expect(!behavior.isOpen)
}

@Test func suppressingAnOpenPanelClosesIt() {
    var behavior = PanelBehavior()
    behavior.pointer(overPanel: true, at: 0)
    behavior.time(passesTo: 1)
    #expect(behavior.isOpen)
    behavior.isSuppressed = true
    #expect(!behavior.isOpen)
}
