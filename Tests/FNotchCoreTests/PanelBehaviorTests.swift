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

// MARK: Art and equalizer beside the closed Notch

private let paused = NowPlaying(title: "Thirteen", artist: "Big Star", isPlaying: false)

@Test func nothingShowsBesideTheNotchWhenNothingIsPlaying() {
    var panel = PanelBehavior()
    panel.time(passesTo: 1)
    #expect(!panel.showsBesideNotch)
    #expect(panel.nextChange == nil)
}

@Test func artAndEqualizerShowBesideTheClosedNotchWhilePlaying() {
    var panel = PanelBehavior()
    panel.playback(song, at: 1)
    #expect(panel.showsBesideNotch)
    panel.time(passesTo: 1000)
    #expect(panel.showsBesideNotch)
    #expect(panel.nextChange == nil)
}

@Test func theyStayForThreeSecondsAfterPausingThenGo() {
    var panel = PanelBehavior()
    panel.playback(song, at: 10)
    panel.playback(paused, at: 20)
    #expect(panel.showsBesideNotch)
    #expect(panel.nextChange == 23)
    panel.time(passesTo: 22.99)
    #expect(panel.showsBesideNotch)
    panel.time(passesTo: 23)
    #expect(!panel.showsBesideNotch)
    #expect(panel.nextChange == nil)
}

@Test func resumingWithinThreeSecondsKeepsThemAndForgetsTheDeadline() {
    var panel = PanelBehavior()
    panel.playback(song, at: 10)
    panel.playback(paused, at: 20)
    panel.playback(song, at: 22)
    #expect(panel.nextChange == nil)
    panel.time(passesTo: 30)
    #expect(panel.showsBesideNotch)
}

@Test func reportsWhilePausedDoNotExtendTheThreeSeconds() {
    var panel = PanelBehavior()
    panel.playback(song, at: 10)
    panel.playback(paused, at: 20)
    panel.playback(paused, at: 22)
    #expect(panel.nextChange == 23)
}

@Test func pausingAgainAfterResumingStartsANewThreeSeconds() {
    var panel = PanelBehavior()
    panel.playback(song, at: 10)
    panel.playback(paused, at: 20)
    panel.playback(song, at: 21)
    panel.playback(paused, at: 30)
    #expect(panel.nextChange == 33)
}

@Test func somethingAlreadyPausedWhenReadShowsNothing() {
    var panel = PanelBehavior()
    panel.playback(paused, at: 5)
    #expect(!panel.showsBesideNotch)
    #expect(panel.nextChange == nil)
}

@Test func theySkipTheWaitWhenTheSourceDisappears() {
    var panel = PanelBehavior()
    panel.playback(song, at: 10)
    panel.playback(nil, at: 11)
    #expect(!panel.showsBesideNotch)
    #expect(panel.nextChange == nil)
    var other = PanelBehavior()
    other.playback(song, at: 10)
    other.playback(paused, at: 20)
    other.playback(nil, at: 21)
    #expect(!other.showsBesideNotch)
    #expect(other.nextChange == nil)
}

@Test func theyAreNotShownBesideTheNotchWhileThePanelIsOpen() {
    var panel = openPanel()
    panel.playback(song, at: 1)
    #expect(!panel.showsBesideNotch)
    panel.pointer(overPanel: false, at: 2)
    panel.time(passesTo: 2.3)
    #expect(panel.showsBesideNotch)
}

@Test func pausingDuringAPendingHoverWakesForTheEarlierChangeFirst() {
    var panel = PanelBehavior()
    panel.playback(song, at: 0)
    panel.pointer(overPanel: true, at: 10)
    panel.playback(paused, at: 10.05)
    // The hover opens at 10.1, before the 3 s are up.
    #expect(panel.nextChange == 10.1)
    panel.time(passesTo: 10.1)
    #expect(panel.isOpen)
    #expect(!panel.showsBesideNotch)
    #expect(panel.nextChange == nil)
}

@Test func theDeadlineIsStillDueWhenThePendingHoverEndsFirst() {
    var panel = PanelBehavior()
    panel.playback(song, at: 0)
    panel.pointer(overPanel: true, at: 10)
    panel.playback(paused, at: 10.0625)
    panel.pointer(overPanel: false, at: 10.0625)
    #expect(panel.nextChange == 13.0625)
    panel.time(passesTo: 13.0625)
    #expect(!panel.showsBesideNotch)
}

@Test func closingAfterPausingShowsThemAgainUntilTheDeadline() {
    var panel = openPanel()
    panel.playback(song, at: 0)
    panel.playback(paused, at: 1)
    panel.pointer(overPanel: false, at: 1)
    #expect(panel.nextChange == 1.3)
    panel.time(passesTo: 1.3)
    #expect(panel.showsBesideNotch)
    #expect(panel.nextChange == 4)
}

@Test func aScreenResetClosesThePanelButKeepsWhatIsBesideTheNotch() {
    var panel = openPanel()
    panel.playback(song, at: 1)
    panel.playback(paused, at: 2)
    panel.pointer(overPanel: false, at: 2)
    panel.reset()
    #expect(!panel.isOpen)
    #expect(panel.content == .nowPlaying(paused))
    #expect(panel.showsBesideNotch)
    #expect(panel.nextChange == 5)
}

@Test func aScreenResetKeepsThePlayingStateSoLaterPausingStillWaits() {
    var panel = PanelBehavior()
    panel.playback(song, at: 1)
    panel.reset()
    panel.playback(paused, at: 4)
    #expect(panel.showsBesideNotch)
    #expect(panel.nextChange == 7)
}

// MARK: Music player off

@Test func theMusicPlayerIsOnByDefault() {
    #expect(PanelBehavior().musicPlayerOn)
}

@Test func withTheMusicPlayerOffThePanelShowsTheIdleViewWhileSomethingPlays() {
    var panel = PanelBehavior()
    panel.musicPlayerOn = false
    panel.playback(song, at: 0)
    #expect(panel.content == .idle)
    #expect(!panel.showsBesideNotch)
    #expect(!panel.animatesProgress)
}

@Test func turningTheMusicPlayerOffWhilePlayingShowsTheIdleViewAtOnce() {
    var panel = PanelBehavior()
    panel.playback(song, at: 0)
    #expect(panel.showsBesideNotch)
    panel.musicPlayerOn = false
    #expect(panel.content == .idle)
    #expect(!panel.showsBesideNotch)
}

@Test func turningTheMusicPlayerOffWhilePlayingWhenOpenStopsTheProgressBar() {
    var panel = openPanel()
    panel.playback(song, at: 1)
    #expect(panel.animatesProgress)
    panel.musicPlayerOn = false
    #expect(panel.content == .idle)
    #expect(!panel.animatesProgress)
    #expect(panel.isOpen)
}

@Test func turningTheMusicPlayerOffDuringTheThreeSecondsAfterPausingHidesThemAndSchedulesNothing() {
    var panel = PanelBehavior()
    panel.playback(song, at: 0)
    panel.playback(paused, at: 10)
    panel.time(passesTo: 11)
    #expect(panel.showsBesideNotch)
    panel.musicPlayerOn = false
    #expect(!panel.showsBesideNotch)
    #expect(panel.nextChange == nil)
}

@Test func lateUpdatesAfterTurningTheMusicPlayerOffDoNotShow() {
    var panel = PanelBehavior()
    panel.playback(song, at: 0)
    panel.musicPlayerOn = false
    panel.playback(song, at: 1)
    panel.playback(paused, at: 2)
    panel.playback(song, at: 3)
    #expect(panel.content == .idle)
    #expect(!panel.showsBesideNotch)
    #expect(panel.nextChange == nil)
}

@Test func turningTheMusicPlayerBackOnShowsNothingUntilTheNextReport() {
    var panel = PanelBehavior()
    panel.playback(song, at: 0)
    panel.musicPlayerOn = false
    panel.playback(song, at: 1)
    panel.musicPlayerOn = true
    #expect(panel.content == .idle)
    #expect(!panel.showsBesideNotch)
    panel.playback(song, at: 2)
    #expect(panel.content == .nowPlaying(song))
    #expect(panel.showsBesideNotch)
}

@Test func turningTheMusicPlayerBackOnWithinThreeSecondsOfPausingDoesNotBringBackTheOldLinger() {
    var panel = PanelBehavior()
    panel.playback(song, at: 0)
    panel.playback(paused, at: 10)
    panel.musicPlayerOn = false
    panel.time(passesTo: 11)
    panel.musicPlayerOn = true
    #expect(!panel.showsBesideNotch)
    #expect(panel.nextChange == nil)
}

@Test func turningTheMusicPlayerOffKeepsThePanelBehaviorOtherwiseUnchanged() {
    var panel = PanelBehavior(idle: .clockOnly)
    panel.musicPlayerOn = false
    panel.pointer(overPanel: true, at: 0)
    panel.time(passesTo: 0.1)
    #expect(panel.isOpen)
    #expect(panel.showsClock && !panel.showsWave)
}

@Test func resizingHoldsThePanelOpenAndLettingGoClosesIt() {
    var panel = PanelBehavior()
    panel.heldOpen = true
    #expect(panel.isOpen)
    panel.pointer(overPanel: false, at: 1)
    panel.time(passesTo: 5)
    panel.reset()
    #expect(panel.isOpen)
    panel.heldOpen = false
    panel.pointer(overPanel: false, at: 6)
    #expect(panel.isOpen)
    panel.time(passesTo: 6.3)
    #expect(!panel.isOpen)
}
