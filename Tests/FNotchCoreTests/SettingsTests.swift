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
    #expect(Settings(loadingFrom: scratchDefaults()).panelSize == CGSize(width: 440, height: 190))
}

@Test func aChosenPanelSizeIsRememberedByTheNextLaunch() {
    let defaults = scratchDefaults()
    var settings = Settings(loadingFrom: defaults)
    settings.panelSize = CGSize(width: 600, height: 300)
    settings.save(to: defaults)
    #expect(Settings(loadingFrom: defaults).panelSize == CGSize(width: 600, height: 300))
}

@Test func panelSizesOutsideTheRangeAreBroughtBackInside() {
    var settings = Settings()
    settings.panelSize = CGSize(width: 1, height: 9000)
    #expect(settings.panelSize == CGSize(width: 400, height: 400))
    let defaults = scratchDefaults()
    defaults.set(9000.0, forKey: "panelWidth")
    defaults.set(-5.0, forKey: "panelHeight")
    #expect(Settings(loadingFrom: defaults).panelSize == CGSize(width: 800, height: 190))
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
