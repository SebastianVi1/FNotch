import Testing
@testable import FNotchCore

@Test func everyPresetHasATitle() {
    #expect(SettingsPreset.allCases.map(\.title) == ["Minimal", "Music", "Focus", "Everything"])
}

@Test func minimalPresetShowsNoWidgets() {
    let applied = SettingsPreset.minimal.applied(to: Settings())
    #expect(applied.mirror == false && applied.calendar == false)
    #expect(applied.pomodoro == false && applied.clipboardNotes == false)
    #expect(applied.style == .solid && applied.idle == .clockOnly && applied.panelSize == .small)
}

@Test func focusPresetAddsTheFocusWidgets() {
    let applied = SettingsPreset.focus.applied(to: Settings())
    #expect(applied.calendar && applied.pomodoro && applied.clipboardNotes)
    #expect(applied.mirror == false)
}

@Test func everythingPresetShowsAllWidgets() {
    let applied = SettingsPreset.everything.applied(to: Settings())
    #expect(applied.mirror && applied.calendar && applied.pomodoro && applied.clipboardNotes)
}

@Test func aPresetKeepsTheMusicPlayerAndFullScreenChoices() {
    var settings = Settings()
    settings.musicPlayer = false
    settings.hidesInFullScreen = false
    for preset in SettingsPreset.allCases {
        let applied = preset.applied(to: settings)
        #expect(applied.musicPlayer == false)
        #expect(applied.hidesInFullScreen == false)
    }
}
