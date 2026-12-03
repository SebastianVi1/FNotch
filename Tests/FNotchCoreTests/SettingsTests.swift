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

@Test func styleIsSolidWhenNothingWasChosen() {
    #expect(Settings(loadingFrom: scratchDefaults()).style == .solid)
}

@Test func chosenStyleIsRememberedByTheNextLaunch() {
    let defaults = scratchDefaults()
    var settings = Settings(loadingFrom: defaults)
    settings.style = .translucent
    settings.save(to: defaults)
    #expect(Settings(loadingFrom: defaults).style == .translucent)
}

@Test func choosingSolidAgainIsRemembered() {
    let defaults = scratchDefaults()
    var settings = Settings(loadingFrom: defaults)
    settings.style = .translucent
    settings.save(to: defaults)
    settings.style = .solid
    settings.save(to: defaults)
    #expect(Settings(loadingFrom: defaults).style == .solid)
}

@Test func anUnreadableSavedStyleFallsBackToSolid() {
    let defaults = scratchDefaults()
    defaults.set("frosted-glass-2", forKey: "style")
    #expect(Settings(loadingFrom: defaults).style == .solid)
}

@Test func idleViewShowsClockAndWaveWhenNothingWasChosen() {
    #expect(Settings(loadingFrom: scratchDefaults()).idle == .clockAndWave)
}

@Test func chosenIdleViewIsRememberedByTheNextLaunch() {
    let defaults = scratchDefaults()
    for choice in IdleChoice.allCases {
        var settings = Settings(loadingFrom: defaults)
        settings.idle = choice
        settings.save(to: defaults)
        #expect(Settings(loadingFrom: defaults).idle == choice)
    }
}

@Test func anUnreadableSavedIdleChoiceFallsBackToClockAndWave() {
    let defaults = scratchDefaults()
    defaults.set("disco", forKey: "idle")
    #expect(Settings(loadingFrom: defaults).idle == .clockAndWave)
}

@Test func theMusicPlayerIsOnWhenNothingWasChosen() {
    #expect(Settings(loadingFrom: scratchDefaults()).musicPlayer)
}

@Test func turningTheMusicPlayerOffIsRememberedByTheNextLaunch() {
    let defaults = scratchDefaults()
    var settings = Settings(loadingFrom: defaults)
    settings.musicPlayer = false
    settings.save(to: defaults)
    #expect(!Settings(loadingFrom: defaults).musicPlayer)
    settings.musicPlayer = true
    settings.save(to: defaults)
    #expect(Settings(loadingFrom: defaults).musicPlayer)
}

@Test func onlyTheTranslucentStyleHasColorInTheBackground() {
    #expect(!Style.solid.showsGlow)
    #expect(Style.translucent.showsGlow)
}

@Test func thePanelHasItsDefaultSizeWhenNothingWasChosen() {
    #expect(Settings(loadingFrom: scratchDefaults()).panelSize == .small)
}

@Test func aChosenPanelSizeIsRememberedByTheNextLaunch() {
    let defaults = scratchDefaults()
    var settings = Settings(loadingFrom: defaults)
    settings.panelSize = .medium
    settings.save(to: defaults)
    #expect(Settings(loadingFrom: defaults).panelSize == .medium)
}

@Test func anUnknownSavedPanelSizeGivesTheDefault() {
    let defaults = scratchDefaults()
    defaults.set("huge", forKey: "panelSize")
    #expect(Settings(loadingFrom: defaults).panelSize == .small)
}

@Test func aSavedLargeOrExtraLargeSizeFallsBackToTheDefault() {
    for removed in ["large", "extraLarge"] {
        let defaults = scratchDefaults()
        defaults.set(removed, forKey: "panelSize")
        #expect(Settings(loadingFrom: defaults).panelSize == .small)
    }
}

@Test func onlyBlackAndWhiteDropsColorAndItsBackgroundIsBlackToo() {
    #expect(Style.solid.showsColor)
    #expect(Style.translucent.showsColor)
    #expect(!Style.blackAndWhite.showsColor)
    #expect(!Style.blackAndWhite.showsGlow)
}

@Test func everyStyleIsRememberedByTheNextLaunch() {
    let defaults = scratchDefaults()
    for style in Style.allCases {
        var settings = Settings()
        settings.style = style
        settings.save(to: defaults)
        #expect(Settings(loadingFrom: defaults).style == style)
    }
}
