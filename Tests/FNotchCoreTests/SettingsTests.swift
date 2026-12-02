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
