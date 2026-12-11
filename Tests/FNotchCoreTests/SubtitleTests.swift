import Foundation
import Testing
@testable import FNotchCore

private func scratchDefaults() -> UserDefaults {
    let name = "FNotchTests.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return defaults
}

@Test func subtitleIsOffWhenNothingWasChosen() {
    #expect(Settings().subtitle == .off)
    #expect(Settings(loadingFrom: scratchDefaults()).subtitle == .off)
}

@Test func chosenSubtitlePlacementIsRememberedByTheNextLaunch() {
    for placement in SubtitlePlacement.allCases {
        let defaults = scratchDefaults()
        var settings = Settings(loadingFrom: defaults)
        settings.subtitle = placement
        settings.save(to: defaults)
        #expect(Settings(loadingFrom: defaults).subtitle == placement)
    }
}

@Test func anUnreadableSubtitlePlacementFallsBackToOff() {
    let defaults = scratchDefaults()
    defaults.set("somewhere", forKey: "subtitle")
    #expect(Settings(loadingFrom: defaults).subtitle == .off)
}

@Test func subtitleLineIsTitleThenArtist() {
    #expect(NowPlaying(title: "Song", artist: "Band").subtitleLine == "Song — Band")
}

@Test func subtitleLineLeavesOutAnArtistThatIsMissingOrBlank() {
    #expect(NowPlaying(title: "Song", artist: nil).subtitleLine == "Song")
    #expect(NowPlaying(title: "Song", artist: "  ").subtitleLine == "Song")
}

@Test func subtitleLineIsNilWithoutATitle() {
    #expect(NowPlaying(title: "  ", artist: "Band").subtitleLine == nil)
}

@Test func subtitleShowsOnlyWhileTheClosedPanelShowsTheTrack() {
    var behavior = PanelBehavior()
    behavior.subtitlePlacement = .below
    behavior.playback(NowPlaying(title: "Song", artist: "Band"), at: 0)
    #expect(behavior.subtitle == "Song — Band")
}

@Test func noSubtitleWhenTheSettingIsOff() {
    var behavior = PanelBehavior()
    behavior.playback(NowPlaying(title: "Song", artist: "Band"), at: 0)
    #expect(behavior.subtitle == nil)
}

@Test func noSubtitleWhenNothingIsPlaying() {
    var behavior = PanelBehavior()
    behavior.subtitlePlacement = .beside
    #expect(behavior.subtitle == nil)
}

@Test func insideSubtitleShowsOnlyWhileThePanelIsOpen() {
    var behavior = PanelBehavior()
    behavior.subtitlePlacement = .beside
    behavior.playback(NowPlaying(title: "Song", artist: "Band"), at: 0)
    #expect(behavior.subtitle == nil)
    behavior.pointer(overPanel: true, at: 0)
    behavior.time(passesTo: 1)
    #expect(behavior.isOpen)
    #expect(behavior.subtitle == "Song — Band")
}

@Test func belowSubtitleNeverShowsWhileThePanelIsOpen() {
    var behavior = PanelBehavior()
    behavior.subtitlePlacement = .below
    behavior.playback(NowPlaying(title: "Song", artist: "Band"), at: 0)
    behavior.pointer(overPanel: true, at: 0)
    behavior.time(passesTo: 1)
    #expect(behavior.subtitle == nil)
}
