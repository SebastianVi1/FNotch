import Foundation
import Testing
@testable import FNotchCore

@Test func aMadeUpAliasIsTwoWords() {
    var generator = SystemRandomNumberGenerator()
    for _ in 0..<20 {
        let words = LocalSendAlias.random(using: &generator).split(separator: " ")
        #expect(words.count == 2)
    }
}

@Test func aTypedAliasLosesItsSurroundingSpacesAndIsCut() {
    #expect(LocalSendAlias.cleaned("  Studio Mac \n") == "Studio Mac")
    #expect(LocalSendAlias.cleaned(String(repeating: "a", count: 100))?.count == LocalSendAlias.maximumLength)
}

@Test func anAliasWithNothingInItIsRefused() {
    #expect(LocalSendAlias.cleaned("") == nil)
    #expect(LocalSendAlias.cleaned("   ") == nil)
}

@Test func theFirstLaunchMakesUpAnAliasAndLaterLaunchesKeepIt() {
    let name = "FNotchTests.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defer { defaults.removePersistentDomain(forName: name) }
    let first = Settings(loadingFrom: defaults)
    #expect(first.localSendAlias.split(separator: " ").count == 2)
    first.save(to: defaults)
    #expect(Settings(loadingFrom: defaults).localSendAlias == first.localSendAlias)
}

@Test func aChosenAliasIsRememberedByTheNextLaunch() {
    let name = "FNotchTests.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defer { defaults.removePersistentDomain(forName: name) }
    var settings = Settings(loadingFrom: defaults)
    settings.localSendAlias = "Studio Mac"
    settings.save(to: defaults)
    #expect(Settings(loadingFrom: defaults).localSendAlias == "Studio Mac")
}
