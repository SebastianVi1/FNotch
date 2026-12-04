import Foundation
import Testing
@testable import FNotchCore

private func scratchDefaults() -> UserDefaults {
    let name = "FNotchTests.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return defaults
}

private func openMirrorPanel() -> PanelBehavior {
    var panel = PanelBehavior()
    panel.mirrorOn = true
    panel.pointer(overPanel: true, at: 0)
    panel.time(passesTo: 0.1)
    return panel
}

private let playing = NowPlaying(title: "Thirteen", artist: "Big Star", isPlaying: true)

// MARK: Settings

@Test func mirrorIsOffWhenNothingWasChosen() {
    #expect(Settings(loadingFrom: scratchDefaults()).mirror == false)
}

@Test func mirrorChoiceRoundTrips() {
    for value in [true, false] {
        let defaults = scratchDefaults()
        var settings = Settings(loadingFrom: defaults)
        settings.mirror = value
        settings.save(to: defaults)
        #expect(Settings(loadingFrom: defaults).mirror == value)
    }
}

@Test func unreadableMirrorValueGivesOff() {
    let defaults = scratchDefaults()
    defaults.set("banana", forKey: "mirror")
    #expect(Settings(loadingFrom: defaults).mirror == false)
    defaults.set(["x"], forKey: "mirror")
    #expect(Settings(loadingFrom: defaults).mirror == false)
}

// MARK: Size

@Test func openSizeWithoutMirrorIsThePanelSize() {
    for size in PanelSize.allCases {
        #expect(size.openSize(widgets: []) == size.size)
    }
}

@Test func openSizeWithMirrorIsWiderByTheColumnOnly() {
    for size in PanelSize.allCases {
        let open = size.openSize(widgets: [.mirror])
        #expect(open.width == size.size.width + size.mirrorWidth)
        #expect(open.height == size.size.height)
    }
    #expect(PanelSize.small.mirrorWidth == 130)
    #expect(PanelSize.medium.mirrorWidth == 130 * PanelSize.medium.scale)
}

// MARK: Behavior

@Test func clickingTogglesTheMirrorWhileOpen() {
    var panel = openMirrorPanel()
    #expect(!panel.showsMirror)
    panel.toggleMirror()
    #expect(panel.showsMirror)
    panel.toggleMirror()
    #expect(!panel.showsMirror)
}

@Test func toggleIsIgnoredWhileClosed() {
    var panel = PanelBehavior()
    panel.mirrorOn = true
    panel.toggleMirror()
    #expect(!panel.showsMirror)
}

@Test func toggleIsIgnoredWhenMirrorIsNotAdded() {
    var panel = openMirrorPanel()
    panel.mirrorOn = false
    panel.toggleMirror()
    #expect(!panel.showsMirror)
}

@Test func hideMirrorTurnsItOff() {
    var panel = openMirrorPanel()
    panel.toggleMirror()
    panel.hideMirror()
    #expect(!panel.showsMirror)
    panel.hideMirror()
    #expect(!panel.showsMirror)
}

@Test func closingByThePointerLeavingClearsTheMirrorAfterTheDelay() {
    var panel = openMirrorPanel()
    panel.toggleMirror()
    panel.pointer(overPanel: false, at: 1)
    panel.time(passesTo: 1.29)
    #expect(panel.isOpen)
    #expect(panel.showsMirror)
    panel.time(passesTo: 1.3)
    #expect(!panel.isOpen)
    #expect(!panel.showsMirror)
}

@Test func resetClearsTheMirror() {
    var panel = openMirrorPanel()
    panel.toggleMirror()
    panel.reset()
    #expect(!panel.isOpen)
    #expect(!panel.showsMirror)
}

@Test func removingTheMirrorClearsIt() {
    var panel = openMirrorPanel()
    panel.toggleMirror()
    panel.mirrorOn = false
    #expect(!panel.showsMirror)
    #expect(panel.isOpen)
}

@Test func reopeningDoesNotRestoreTheMirror() {
    var panel = openMirrorPanel()
    panel.toggleMirror()
    panel.pointer(overPanel: false, at: 1)
    panel.time(passesTo: 1.3)
    panel.pointer(overPanel: true, at: 2)
    panel.time(passesTo: 2.1)
    #expect(panel.isOpen)
    #expect(!panel.showsMirror)
}

@Test func heldOpenKeepsTheMirrorWhilePointerIsAway() {
    var panel = openMirrorPanel()
    panel.toggleMirror()
    panel.heldOpen = true
    panel.pointer(overPanel: false, at: 1)
    panel.time(passesTo: 5)
    #expect(panel.isOpen)
    #expect(panel.showsMirror)
}

@Test func resetWhileHeldOpenKeepsThePanelAndItsMirror() {
    var panel = openMirrorPanel()
    panel.toggleMirror()
    panel.heldOpen = true
    panel.reset()
    #expect(panel.isOpen)
    #expect(panel.showsMirror)
}

@Test func movingWithinThePanelKeepsTheMirror() {
    var panel = openMirrorPanel()
    panel.toggleMirror()
    panel.pointer(overPanel: true, at: 1)
    panel.pointer(overPanel: false, at: 1.1)
    panel.pointer(overPanel: true, at: 1.2)
    panel.time(passesTo: 3)
    #expect(panel.isOpen)
    #expect(panel.showsMirror)
}

@Test func playbackChangesKeepTheMirror() {
    var panel = openMirrorPanel()
    panel.toggleMirror()
    panel.playback(playing, at: 1)
    #expect(panel.showsMirror)
    panel.playback(NowPlaying(title: "Thirteen", artist: "Big Star", isPlaying: false), at: 2)
    #expect(panel.showsMirror)
    panel.playback(nil, at: 3)
    #expect(panel.showsMirror)
    #expect(panel.isOpen)
}
