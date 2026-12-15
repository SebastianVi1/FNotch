import Foundation
import Testing
@testable import FNotchCore

private func scratchDefaults() -> UserDefaults {
    let name = "FNotchTests.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return defaults
}

private let base = Date(timeIntervalSinceReferenceDate: 800_000_000)

private func later(_ seconds: TimeInterval) -> Date { base.addingTimeInterval(seconds) }

/// `advanceIfFinished` is mutating, which `#expect` cannot call on a variable.
private func advance(_ timer: inout PomodoroTimer, at now: Date) -> Bool {
    timer.advanceIfFinished(now: now)
}

private func running(_ phase: PomodoroPhase = .focus) -> PomodoroTimer {
    var timer = PomodoroTimer()
    if phase == .breakTime {
        timer.toggle(now: base)
        _ = timer.advanceIfFinished(now: later(1500))
    }
    timer.toggle(now: base)
    return timer
}

// MARK: Settings

@Test func pomodoroIsOffWhenNothingWasChosen() {
    #expect(Settings().pomodoro == false)
    #expect(Settings(loadingFrom: scratchDefaults()).pomodoro == false)
}

@Test func pomodoroIsSavedUnderItsKeyAndRoundTrips() {
    for value in [true, false] {
        let defaults = scratchDefaults()
        var settings = Settings()
        settings.pomodoro = value
        settings.save(to: defaults)
        #expect(defaults.object(forKey: "pomodoro") as? Bool == value)
        let loaded = Settings(loadingFrom: defaults)
        #expect(loaded.pomodoro == value)
        #expect(loaded.calendar == false)
        #expect(loaded.mirror == false)
    }
}

@Test func savedSettingsWithoutThePomodoroKeyDecodeToOffAndKeepTheRest() {
    let defaults = scratchDefaults()
    defaults.set(true, forKey: "mirror")
    defaults.set(true, forKey: "calendar")
    defaults.set("medium", forKey: "panelSize")
    let loaded = Settings(loadingFrom: defaults)
    #expect(loaded.pomodoro == false)
    #expect(loaded.mirror == true)
    #expect(loaded.calendar == true)
    #expect(loaded.panelSize == .medium)
}

@Test func unreadablePomodoroValueGivesOff() {
    let defaults = scratchDefaults()
    defaults.set("banana", forKey: "pomodoro")
    #expect(Settings(loadingFrom: defaults).pomodoro == false)
}

@Test func pomodoroBehaviorFlagIsOffByDefaultAndIndependentOfTheOpenPanel() {
    var panel = PanelBehavior()
    #expect(!panel.pomodoroOn)
    panel.pomodoroOn = true
    panel.heldOpen = true
    panel.reset()
    panel.heldOpen = false
    panel.reset()
    #expect(!panel.isOpen)
    #expect(panel.pomodoroOn)
}

// MARK: Size

@Test func widgetsAreOrderedMirrorCalendarPomodoroThenClipboardNotes() {
    #expect(Widget.allCases == [.mirror, .calendar, .pomodoro, .clipboardNotes])
}

@Test func pomodoroWidthIs120TimesTheScale() {
    #expect(PanelSize.small.pomodoroWidth == 120)
    #expect(PanelSize.medium.pomodoroWidth == 120 * PanelSize.medium.scale)
    for size in PanelSize.allCases { #expect(size.width(of: .pomodoro) == size.pomodoroWidth) }
}

@Test func openSizeAddsThePomodoroColumnToTheOthers() {
    for size in PanelSize.allCases {
        let plain = size.size
        #expect(size.openSize(widgets: []) == plain)
        #expect(size.openSize(widgets: [.pomodoro]).width == plain.width + size.pomodoroWidth)
        #expect(size.openSize(widgets: [.mirror, .pomodoro]).width
                == plain.width + size.mirrorWidth + size.pomodoroWidth)
        #expect(size.openSize(widgets: [.calendar, .pomodoro]).width
                == plain.width + size.calendarWidth + size.pomodoroWidth)
        #expect(size.openSize(widgets: [.mirror, .calendar, .pomodoro]).width
                == plain.width + size.mirrorWidth + size.calendarWidth + size.pomodoroWidth)
        for widgets in [Set<Widget>([.pomodoro]), [.mirror, .calendar, .pomodoro]] {
            #expect(size.openSize(widgets: widgets).height == plain.height)
        }
        // Without it, the other sizes are what they were.
        #expect(size.openSize(widgets: [.mirror, .calendar]).width
                == plain.width + size.mirrorWidth + size.calendarWidth)
    }
}

@Test func allFourWidgetsAre1164AtMedium() {
    #expect(PanelSize.small.openSize(widgets: Set(Widget.allCases)).width == CGFloat(970))
    // The scale is 1.2, so the sum is 1164 only up to floating point.
    #expect(abs(PanelSize.medium.openSize(widgets: Set(Widget.allCases)).width - 1164) < 0.001)
}

// MARK: Phases

@Test func phasesHaveFixedDurationsAndAlternate() {
    #expect(PomodoroPhase.focus.duration == 1500)
    #expect(PomodoroPhase.breakTime.duration == 300)
    #expect(PomodoroPhase.focus.next == .breakTime)
    #expect(PomodoroPhase.breakTime.next == .focus)
}

// MARK: Timer

@Test func newTimerIsFocusAndReady() {
    let timer = PomodoroTimer()
    #expect(timer.phase == .focus)
    #expect(timer.run == .ready)
    #expect(timer.remaining(now: base) == 1500)
    #expect(timer.progress(now: base) == 0)
    #expect(!timer.isRunning)
}

@Test func toggleFromReadyRunsForTheFullDuration() {
    var timer = PomodoroTimer()
    timer.toggle(now: base)
    #expect(timer.run == .running(endsAt: later(1500)))
    #expect(timer.phase == .focus)
    #expect(timer.isRunning)
}

@Test func toggleFromReadyInBreakRunsFiveMinutes() {
    var timer = running()
    #expect(advance(&timer, at: later(1500)))
    timer.toggle(now: later(2000))
    #expect(timer.run == .running(endsAt: later(2300)))
}

@Test func toggleWhileRunningPausesWithTheRemainingTime() {
    var timer = running()
    timer.toggle(now: later(400))
    #expect(timer.run == .paused(remaining: 1100))
    #expect(!timer.isRunning)
}

@Test func toggleWhilePausedResumesForTheRemainingTime() {
    var timer = running()
    timer.toggle(now: later(400))
    timer.toggle(now: later(1000))
    #expect(timer.run == .running(endsAt: later(2100)))
    #expect(timer.phase == .focus)
}

@Test func pausedTimeDoesNotPassWhilePaused() {
    var timer = running()
    timer.toggle(now: later(400))
    #expect(timer.remaining(now: later(400)) == 1100)
    #expect(timer.remaining(now: later(99999)) == 1100)
    #expect(timer.progress(now: later(99999)) == timer.progress(now: later(400)))
}

@Test func remainingAndProgressWhileRunning() {
    let timer = running()
    #expect(timer.remaining(now: base) == 1500)
    #expect(timer.progress(now: base) == 0)
    #expect(timer.remaining(now: later(375)) == 1125)
    #expect(timer.progress(now: later(375)) == 0.25)
    #expect(timer.remaining(now: later(1500)) == 0)
    #expect(timer.progress(now: later(1500)) == 1)
}

@Test func progressWhilePausedIsElapsedOverDuration() {
    var timer = running()
    timer.toggle(now: later(750))
    #expect(timer.remaining(now: later(800)) == 750)
    #expect(timer.progress(now: later(800)) == 0.5)
}

@Test func remainingIsClampedAtZeroAndProgressAtOne() {
    let timer = running()
    #expect(timer.remaining(now: later(1501)) == 0)
    #expect(timer.remaining(now: later(100_000)) == 0)
    #expect(timer.progress(now: later(100_000)) == 1)
    // A clock set backwards never shows more than the full duration.
    #expect(timer.remaining(now: later(-60)) == 1500)
    #expect(timer.progress(now: later(-60)) == 0)
}

@Test func remainingUsesTheBreakDurationInBreak() {
    var timer = running(.breakTime)
    #expect(timer.phase == .breakTime)
    #expect(timer.remaining(now: base) == 300)
    #expect(timer.progress(now: later(150)) == 0.5)
    timer.toggle(now: later(60))
    #expect(timer.run == .paused(remaining: 240))
}

@Test func advanceDoesNothingBeforeTheEnd() {
    var timer = running()
    let before = timer
    #expect(!advance(&timer, at: later(1499.9)))
    #expect(timer == before)
}

@Test func advanceAtTheEndSwitchesToBreakReady() {
    var timer = running()
    #expect(advance(&timer, at: later(1500)))
    #expect(timer.phase == .breakTime)
    #expect(timer.run == .ready)
    #expect(timer.remaining(now: later(1500)) == 300)
}

@Test func advanceAfterTheEndMuchLaterStillSwitchesOnce() {
    var timer = running()
    #expect(advance(&timer, at: later(50_000)))
    #expect(timer.phase == .breakTime)
    #expect(timer.run == .ready)
    // Ready does not start by itself, so a later tick finds nothing to do.
    #expect(!advance(&timer, at: later(100_000)))
    #expect(timer.phase == .breakTime)
}

@Test func advanceGoesFocusBreakFocus() {
    var timer = running()
    #expect(advance(&timer, at: later(1500)))
    timer.toggle(now: later(1600))
    #expect(!advance(&timer, at: later(1899)))
    #expect(advance(&timer, at: later(1900)))
    #expect(timer.phase == .focus)
    #expect(timer.run == .ready)
}

@Test func advanceIgnoresReadyAndPaused() {
    var timer = PomodoroTimer()
    #expect(!advance(&timer, at: later(100_000)))
    timer.toggle(now: base)
    timer.toggle(now: later(10))
    #expect(!advance(&timer, at: later(100_000)))
    #expect(timer.run == .paused(remaining: 1490))
}

@Test func resetFromEveryStateGoesBackToFocusReady() {
    var ready = PomodoroTimer()
    ready.reset()
    #expect(ready == PomodoroTimer())

    var runningFocus = running()
    runningFocus.reset()
    #expect(runningFocus == PomodoroTimer())

    var pausedFocus = running()
    pausedFocus.toggle(now: later(5))
    pausedFocus.reset()
    #expect(pausedFocus == PomodoroTimer())

    var readyBreak = running()
    _ = readyBreak.advanceIfFinished(now: later(1500))
    readyBreak.reset()
    #expect(readyBreak == PomodoroTimer())

    var runningBreak = running(.breakTime)
    runningBreak.reset()
    #expect(runningBreak == PomodoroTimer())

    var pausedBreak = running(.breakTime)
    pausedBreak.toggle(now: later(5))
    pausedBreak.reset()
    #expect(pausedBreak == PomodoroTimer())
}

@Test func displayMirrorsTheTimerAndComputesTheSameTimes() {
    var timer = running()
    #expect(timer.display == PomodoroDisplay(phase: .focus, run: .running(endsAt: later(1500))))
    #expect(timer.display.remaining(now: later(300)) == timer.remaining(now: later(300)))
    #expect(timer.display.progress(now: later(300)) == timer.progress(now: later(300)))
    timer.toggle(now: later(300))
    #expect(timer.display.run == .paused(remaining: 1200))
    #expect(PomodoroDisplay().remaining(now: base) == 1500)
}

// MARK: Gaps found by the tester

@Test func advanceFiresExactlyAtTheEndInBreakAndNeverBefore() {
    var timer = running(.breakTime)
    #expect(!advance(&timer, at: later(299.999)))
    #expect(timer.phase == .breakTime)
    #expect(advance(&timer, at: later(300)))
    #expect(timer.phase == .focus)
    #expect(timer.run == .ready)
    #expect(timer.remaining(now: later(300)) == 1500)
}

@Test func twoFullCyclesAlternateAndEachEndFiresOnce() {
    var timer = PomodoroTimer()
    var t: TimeInterval = 0
    var ends = 0
    for _ in 0..<2 {
        for phase in [PomodoroPhase.focus, .breakTime] {
            #expect(timer.phase == phase)
            timer.toggle(now: later(t))
            t += phase.duration
            #expect(!advance(&timer, at: later(t - 1)))
            if advance(&timer, at: later(t)) { ends += 1 }
            // A second tick for the same end finds nothing: no second sound, no second callback.
            #expect(!advance(&timer, at: later(t + 1)))
        }
    }
    #expect(ends == 4)
    #expect(timer == PomodoroTimer())
}

@Test func pauseThenResumeAcrossManyTogglesKeepsTheRemainingTime() {
    var timer = running()
    timer.toggle(now: later(100))          // paused with 1400
    timer.toggle(now: later(200))          // running, ends at 1600
    timer.toggle(now: later(300))          // paused with 1300
    #expect(timer.run == .paused(remaining: 1300))
    timer.toggle(now: later(10_000))       // running, ends at 11300
    #expect(timer.run == .running(endsAt: later(11_300)))
    #expect(!advance(&timer, at: later(11_299)))
    #expect(advance(&timer, at: later(11_300)))
}

@Test func toggleAfterTheEndInTheTimerAloneIsAPauseAtZero() {
    // The timer is pure and does not finish by itself on a toggle. The service therefore asks
    // `advanceIfFinished` first; this pins what happens if it did not.
    var timer = running()
    timer.toggle(now: later(1600))
    #expect(timer.run == .paused(remaining: 0))
    #expect(timer.phase == .focus)
}

@Test func pressAfterTheEndFinishesAndSkipsTheToggle() {
    var timer = running()
    let finished = timer.press(now: later(1500.5))   // after the end, before the next tick
    #expect(finished)
    #expect(timer.phase == .breakTime)
    #expect(timer.run == .ready)                     // not paused, not running
    let started = timer.press(now: later(1501))      // the next press starts the break
    #expect(!started)
    #expect(timer.run == .running(endsAt: later(1801)))
}

@Test func pressBeforeTheEndTogglesAndReturnsFalse() {
    var timer = running()
    let paused = timer.press(now: later(100))
    #expect(!paused)
    #expect(timer.phase == .focus)
    #expect(timer.run == .paused(remaining: 1400))
    let resumed = timer.press(now: later(200))
    #expect(!resumed)
    #expect(timer.run == .running(endsAt: later(1600)))
}

@Test func pausedAndDisplayValuesAreClampedEvenWithOddStoredRemaining() {
    let tooMuch = PomodoroDisplay(phase: .focus, run: .paused(remaining: 99_999))
    #expect(tooMuch.remaining(now: base) == 1500)
    #expect(tooMuch.progress(now: base) == 0)
    let negative = PomodoroDisplay(phase: .breakTime, run: .paused(remaining: -5))
    #expect(negative.remaining(now: base) == 0)
    #expect(negative.progress(now: base) == 1)
    let breakRunning = PomodoroDisplay(phase: .breakTime, run: .running(endsAt: later(100)))
    #expect(breakRunning.remaining(now: base) == 100)
    #expect(abs(breakRunning.progress(now: base) - 2.0 / 3.0) < 1e-9)
    for now in [-1000.0, 0, 1, 50, 99, 100, 101, 1e6] {
        let p = breakRunning.progress(now: later(now))
        #expect(p >= 0 && p <= 1)
        let r = breakRunning.remaining(now: later(now))
        #expect(r >= 0 && r <= 300)
    }
}

@Test func resetWhileRunningLeavesNothingToAdvance() {
    var timer = running()
    timer.reset()
    #expect(!advance(&timer, at: later(100_000)))
    #expect(timer.run == .ready)
}

@Test func toggleRunningExactlyAtTheEndPausesAtZeroInTheTimerAlone() {
    var timer = running()
    timer.toggle(now: later(1500))
    #expect(timer.run == .paused(remaining: 0))
}

@Test func pomodoroSizesNeverChangeTheHeightAndLeaveOldCombinationsAlone() {
    for size in PanelSize.allCases {
        for widgets in [Set<Widget>(), [.mirror], [.calendar], [.pomodoro], [.mirror, .calendar],
                        [.mirror, .pomodoro], [.calendar, .pomodoro], [.mirror, .calendar, .pomodoro]] {
            #expect(size.openSize(widgets: widgets).height == size.size.height)
            let expected = widgets.reduce(size.size.width) { $0 + size.width(of: $1) }
            #expect(abs(size.openSize(widgets: widgets).width - expected) < 0.001)
        }
    }
}

@Test func pomodoroSettingChangesNothingElseInTheSavedValues() {
    let defaults = scratchDefaults()
    var settings = Settings()
    settings.localSendAlias = "Brave Pear"
    settings.pomodoro = true
    settings.save(to: defaults)
    var expected = Settings()
    expected.localSendAlias = "Brave Pear"
    expected.pomodoro = true
    #expect(Settings(loadingFrom: defaults) == expected)
}

// MARK: press edges

@Test func pressExactlyAtTheEndFinishesInsteadOfPausingAtZero() {
    var timer = running()
    let pressed1 = timer.press(now: later(1500))
    #expect(pressed1)
    #expect(timer.phase == .breakTime)
    #expect(timer.run == .ready)
}

@Test func pressJustBeforeTheEndPausesWithAlmostNothingLeft() {
    var timer = running()
    let pressed2 = timer.press(now: later(1499.5))
    #expect(!pressed2)
    #expect(timer.phase == .focus)
    #expect(timer.run == .paused(remaining: 0.5))
}

@Test func pressExactlyAtTheEndOfABreakGoesBackToFocusReady() {
    var timer = running(.breakTime)
    let pressed3 = timer.press(now: later(300))
    #expect(pressed3)
    #expect(timer.phase == .focus)
    #expect(timer.run == .ready)
}

@Test func pressFromReadyStartsAndReturnsFalse() {
    var timer = PomodoroTimer()
    let started = timer.press(now: base)
    #expect(!started)
    #expect(timer.run == .running(endsAt: later(1500)))
}

@Test func pressWhilePausedNeverFinishesEvenMuchLater() {
    var timer = running()
    let pressed4 = timer.press(now: later(100))
    #expect(!pressed4)      // paused with 1400
    let pressed5 = timer.press(now: later(100_000))
    #expect(!pressed5)      // resumes; wall time while paused does not count
    #expect(timer.phase == .focus)
    #expect(timer.run == .running(endsAt: later(101_400)))
}

@Test func pressWhilePausedAtZeroResumesAndTheNextPressFinishes() {
    // Not reachable through `press` (it finishes first), only by calling `toggle` at the end.
    var timer = running()
    timer.toggle(now: later(1500))
    #expect(timer.run == .paused(remaining: 0))
    let pressed6 = timer.press(now: later(2000))
    #expect(!pressed6)
    #expect(timer.run == .running(endsAt: later(2000)))
    let pressed7 = timer.press(now: later(2000))
    #expect(pressed7)
    #expect(timer.phase == .breakTime)
    #expect(timer.run == .ready)
}

@Test func pressFinishesOnlyOncePerEnd() {
    var timer = running()
    let pressed8 = timer.press(now: later(1600))
    #expect(pressed8)
    // The second press is a start of the break, not another finish.
    let pressed9 = timer.press(now: later(1600))
    #expect(!pressed9)
    #expect(timer.phase == .breakTime)
    #expect(timer.run == .running(endsAt: later(1900)))
}
