import Testing
@testable import FNotchCore

@Test func panelOpensAfterThePointerRestsOnTheNotch() {
    var panel = PanelBehavior()
    panel.pointer(overPanel: true, at: 0)
    #expect(!panel.isOpen)
    panel.time(passesTo: 0.09)
    #expect(!panel.isOpen)
    panel.time(passesTo: 0.1)
    #expect(panel.isOpen)
}

@Test func passingOverTheNotchDoesNotOpenThePanel() {
    var panel = PanelBehavior()
    panel.pointer(overPanel: true, at: 0)
    panel.pointer(overPanel: false, at: 0.05)
    panel.time(passesTo: 1)
    #expect(!panel.isOpen)
}

private func openPanel() -> PanelBehavior {
    var panel = PanelBehavior()
    panel.pointer(overPanel: true, at: 0)
    panel.time(passesTo: 0.1)
    return panel
}

@Test func panelClosesAfterThePointerLeaves() {
    var panel = openPanel()
    panel.pointer(overPanel: false, at: 1)
    panel.time(passesTo: 1.29)
    #expect(panel.isOpen)
    panel.time(passesTo: 1.3)
    #expect(!panel.isOpen)
}

@Test func leavingAndReturningWithinTheDelayKeepsThePanelOpen() {
    var panel = openPanel()
    panel.pointer(overPanel: false, at: 1)
    panel.pointer(overPanel: true, at: 1.2)
    panel.time(passesTo: 5)
    #expect(panel.isOpen)
}

@Test func pointerMovingWithinTheNotchStillOpensOnSchedule() {
    var panel = PanelBehavior()
    panel.pointer(overPanel: true, at: 0)
    panel.pointer(overPanel: true, at: 0.06)
    panel.pointer(overPanel: true, at: 0.11)
    #expect(panel.isOpen)
}

@Test func nothingIsDueWhileNothingIsPending() {
    var panel = PanelBehavior()
    #expect(panel.nextChange == nil)
    panel.pointer(overPanel: true, at: 2)
    #expect(panel.nextChange == 2.1)
    panel.time(passesTo: 2.1)
    #expect(panel.nextChange == nil)
}

@Test func pointerMovingWhileOpeningKeepsTheScheduledTime() {
    var panel = PanelBehavior()
    panel.pointer(overPanel: true, at: 0)
    panel.pointer(overPanel: true, at: 0.05)
    #expect(panel.nextChange == 0.1)
}

@Test func nothingIsDueOnceTheOpenPanelHasThePointerOverIt() {
    var panel = openPanel()
    panel.pointer(overPanel: true, at: 0.5)
    #expect(panel.nextChange == nil)
}

// MARK: What the open Panel shows

private let song = NowPlaying(title: "Thirteen", artist: "Big Star", isPlaying: true)

@Test func panelShowsTheIdleViewWhenNothingIsPlaying() {
    let panel = PanelBehavior()
    #expect(panel.content == .idle)
}

@Test func panelShowsWhatIsPlaying() {
    var panel = PanelBehavior()
    panel.playback(song)
    #expect(panel.content == .nowPlaying(song))
}

@Test func panelReturnsToTheIdleViewWhenPlaybackEnds() {
    var panel = PanelBehavior()
    panel.playback(song)
    panel.playback(nil)
    #expect(panel.content == .idle)
}

@Test func panelFollowsTheTrackWhenItChanges() {
    var panel = PanelBehavior()
    panel.playback(song)
    let next = NowPlaying(title: "Good Vibrations", artist: "The Beach Boys")
    panel.playback(next)
    #expect(panel.content == .nowPlaying(next))
}

@Test func openingAndClosingDoesNotChangeWhatIsShown() {
    var panel = openPanel()
    panel.playback(song)
    panel.pointer(overPanel: false, at: 1)
    panel.time(passesTo: 1.3)
    #expect(!panel.isOpen)
    #expect(panel.content == .nowPlaying(song))
}

// MARK: Adapter restarts

@Test func anAdapterThatKeepsFailingIsRetriedAFewTimesThenLeftAlone() {
    var policy = AdapterRestartPolicy()
    #expect(policy.adapterExited(afterRunning: 0.1) == 5)
    #expect(policy.adapterExited(afterRunning: 0.1) == 30)
    #expect(policy.adapterExited(afterRunning: 0.1) == nil)
    #expect(policy.adapterExited(afterRunning: 0.1) == nil)
}

@Test func anAdapterThatRanForAWhileGetsAFreshStart() {
    var policy = AdapterRestartPolicy()
    _ = policy.adapterExited(afterRunning: 0.1)
    _ = policy.adapterExited(afterRunning: 0.1)
    #expect(policy.adapterExited(afterRunning: 3600) == 5)
}

@Test func idleViewShowsClockAndWaveByDefault() {
    let panel = PanelBehavior()
    #expect(panel.showsClock)
    #expect(panel.showsWave)
}

@Test func idleViewShowsOnlyWhatWasChosen() {
    var panel = PanelBehavior()
    panel.idle = .clockOnly
    #expect(panel.showsClock && !panel.showsWave)
    panel.idle = .waveOnly
    #expect(!panel.showsClock && panel.showsWave)
    panel.idle = .clockAndWave
    #expect(panel.showsClock && panel.showsWave)
}

@Test func changingTheIdleChoiceKeepsTheOpenPanelOpen() {
    var panel = openPanel()
    panel.idle = .waveOnly
    #expect(panel.isOpen)
}
