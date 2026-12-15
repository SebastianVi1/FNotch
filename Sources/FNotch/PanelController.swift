import AppKit
import FNotchCore
import SwiftUI

@MainActor @Observable
final class PanelModel {
    var isOpen = false
    var notchSize = CGSize.zero
    /// Size of the open Panel, as chosen in Settings.
    var panelSize = PanelSize.small
    /// `panelSize` relative to the smallest preset.
    var scale: CGFloat { panelSize.scale }
    var content = PanelContent.idle
    /// The decoded album art for `content`; nil when there is none or it cannot be read.
    var artwork: NSImage?
    /// Art and equalizer beside the closed Notch; decided by PanelBehavior.
    var showsBesideNotch = false
    /// Whether sound is playing right now; the equalizer is still when it is not.
    var isPlaying = false
    var idle = IdleChoice.clockAndWave
    var style = Style.solid
    /// True only while the Panel is open and the track plays; the progress bar moves then.
    var animatesProgress = false
    var send: (PlaybackCommand) -> Void = { _ in }
    /// The song the Idle view offers to resume; nil when there is none, the Panel shows a
    /// track, or YouTube Music is not installed.
    var resumableSong: LastSong?
    /// The decoded art for `resumableSong`.
    var resumableArtwork: NSImage?
    /// True from the click on resume until YouTube Music plays, or it fails or times out.
    var isResuming = false
    var resume: () -> Void = {}
    /// Brings the app playing the current song to the front.
    var openSource: () -> Void = {}
    /// Whether the Mirror widget is added, making the Panel wider.
    var mirrorOn = false
    /// Whether the Mirror shows the live camera; decided by PanelBehavior.
    var showsMirror = false
    /// Size of the open Panel including the Mirror column; kept equal to the window's.
    var openSize = PanelSize.small.size
    var toggleMirror: () -> Void = {}
    /// Whether the Calendar widget is added, making the Panel wider.
    var calendarOn = false
    /// Does nothing until asked; the controller loads and stops it with the Panel and the setting.
    /// Views read `calendar.display` and call `tapCalendar`.
    let calendar = CalendarService()
    /// A click on the Calendar column. Ignored unless the Panel is open and the widget added.
    var tapCalendar: () -> Void = {}
    /// Whether the Pomodoro widget is added, making the Panel wider.
    var pomodoroOn = false
    /// The timer keeps running while the Panel is closed. Views read `pomodoro.display` and call
    /// `togglePomodoro` / `resetPomodoro`.
    let pomodoro = PomodoroService()
    /// A click on the Pomodoro column. Ignored unless the widget is added.
    var togglePomodoro: () -> Void = {}
    /// Whether the Clipboard notes widget is added, making the Panel wider.
    var clipboardNotesOn = false
    /// The order of the Widget columns, left to right, set in Settings.
    var widgetOrder = Widget.allCases
    /// Where the song's title and artist show beside or below the closed Notch, set in Settings.
    var subtitlePlacement = SubtitlePlacement.off
    /// The subtitle text, nil when none is shown; decided by PanelBehavior.
    var subtitle: String?
    /// Synced lyrics for the song playing; set only while the subtitle is below the Notch.
    var lyrics: SyncedLyrics?
    /// True while the pointer is over the right side of the closed Notch: the wave gives way to
    /// the playback buttons.
    var sideHovered = false
    /// The section the open Panel shows; set by the navbar through `showSection`.
    var section = PanelSection.home
    var showSection: (PanelSection) -> Void = { _ in }
    /// Sends files with AirDrop; false when it could not start.
    var sendAirDrop: ([URL]) -> Bool = { _ in false }
    /// The devices LocalSend found and the file sends to them; views read it directly.
    let localSend = LocalSendService()
    /// Saved clipboard text. Does nothing until asked; views read `clipboardNotes.notes`.
    let clipboardNotes = ClipboardNotesService()
    /// Whether a Widget is added (its setting is on).
    func isAdded(_ widget: Widget) -> Bool {
        switch widget {
        case .mirror: mirrorOn
        case .calendar: calendarOn
        case .pomodoro: pomodoroOn
        case .clipboardNotes: clipboardNotesOn
        }
    }

    /// Presses Paste: saves the clipboard's text, false when there was none. Ignored unless added.
    var saveClipboardNote: () -> Bool = { false }
    /// A click on a note: puts it on the clipboard. Ignored unless the widget is added.
    var copyClipboardNote: (String) -> Void = { _ in }
    /// The cross on a note. Ignored unless the widget is added.
    var removeClipboardNote: (String) -> Void = { _ in }
    /// Back to focus, ready. Ignored unless the widget is added.
    var resetPomodoro: () -> Void = {}
    /// Touches nothing until `start()`; the controller starts and stops it with `showsMirror`.
    let camera = Camera()
}

/// The Panel is non-activating, so its first click must be accepted explicitly; this lets
/// the gear work at once without FNotch taking focus from the other app.
private final class FirstClickHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

/// Owns the window around the Notch and decides when the Panel opens and closes.
///
/// The window always has the open size and resizes only when the user changes that size in
/// Settings; otherwise only the shape inside it animates. While closed it ignores the mouse, so it never blocks clicks.
@MainActor
final class PanelController {
    private let model = PanelModel()
    private let window: NSPanel
    private var geometry: PanelGeometry?
    private var behavior = PanelBehavior()
    /// Whether the Calendar was last told the Panel is open with the widget added.
    private var calendarRuns = false
    /// Whether the pointer is over the side controls of the closed Notch (set by evaluatePointer).
    private var pointerOnSideControls = false
    /// The song whose lyrics were last asked for, and the lookup in progress.
    private var lyricsKey: String?
    private var lyricsTask: Task<Void, Never>?
    private var wake: Task<Void, Never>?
    private var scheduledDue: Double?
    private var monitors: [Any] = []
    private var nowPlayingMonitor: NowPlayingMonitor?
    /// The artwork bytes `model.artwork` was decoded from.
    private var shownArtwork: Data?
    private var shownResumableArtwork: Data?
    private var resumeFlow = ResumeFlow()
    private var resumeTimeout: Task<Void, Never>?
    /// Where YouTube Music is installed; looked up when the Panel opens.
    private var youTubeMusicURL: URL?
    /// Serial on purpose: saves must reach the disk in the order they were made, so an older
    /// song can never overwrite a newer one.
    private static let saveQueue = DispatchQueue(label: "FNotch.lastSong", qos: .utility)

    private static var lastSongFile: URL {
        URL.applicationSupportDirectory.appending(path: "FNotch/last-song.json")
    }

    init() {
        window = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                         backing: .buffered, defer: false)
        window.level = NSWindow.Level(rawValue: NSWindow.Level.mainMenu.rawValue + 3)
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        window.backgroundColor = .clear
        window.isOpaque = false
        window.hasShadow = false
        window.hidesOnDeactivate = false
        window.ignoresMouseEvents = true
        window.contentView = FirstClickHostingView(rootView: PanelView(model: model))

        model.send = { PlaybackCommander.send($0) }
        model.resume = { [weak self] in self?.resume() }
        model.openSource = { [weak self] in self?.openSource() }
        model.toggleMirror = { [weak self] in self?.toggleMirror() }
        model.showSection = { [weak self] section in
            guard let self else { return }
            self.behavior.show(section)
            self.syncModel()
        }
        model.sendAirDrop = { AirDropService.send($0) }
        model.tapCalendar = { [weak self] in self?.tapCalendar() }
        model.togglePomodoro = { [weak self] in
            guard let self, self.behavior.pomodoroOn else { return }
            self.model.pomodoro.toggle()
        }
        model.resetPomodoro = { [weak self] in
            guard let self, self.behavior.pomodoroOn else { return }
            self.model.pomodoro.reset()
        }
        model.saveClipboardNote = { [weak self] in
            guard let self, self.behavior.clipboardNotesOn else { return false }
            return self.model.clipboardNotes.saveFromClipboard()
        }
        model.copyClipboardNote = { [weak self] note in
            guard let self, self.behavior.clipboardNotesOn else { return }
            self.model.clipboardNotes.copy(note)
        }
        model.removeClipboardNote = { [weak self] note in
            guard let self, self.behavior.clipboardNotesOn else { return }
            self.model.clipboardNotes.remove(note)
        }
        // Opens the Panel for the usual 2 s so the user sees the phase change. Only while added.
        model.pomodoro.onPhaseEnded = { [weak self] in
            guard let self, self.behavior.pomodoroOn else { return }
            AppSettings.shared.holdPanelOpen()
        }
        // The window needs the wide size from the first placement.
        behavior.mirrorOn = AppSettings.shared.mirror
        behavior.calendarOn = AppSettings.shared.calendar
        behavior.pomodoroOn = AppSettings.shared.pomodoro
        behavior.clipboardNotesOn = AppSettings.shared.clipboardNotes
        behavior.widgetOrder = AppSettings.shared.widgetOrder
        behavior.subtitlePlacement = AppSettings.shared.subtitle
        behavior.lastSong = LastSong.load(from: Self.lastSongFile)
        youTubeMusicURL = Self.installedYouTubeMusic()
        placeOnBuiltInScreen()
        observeAppearance()
        observeMusicPlayer()
        observePanelSize()
        observeMirror()
        observeCalendar()
        observePomodoro()
        observeClipboardNotes()
        observeWidgetOrder()
        observeHidesInFullScreen()
        for name in [NSWorkspace.activeSpaceDidChangeNotification, NSWorkspace.didActivateApplicationNotification] {
            NSWorkspace.shared.notificationCenter.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.refreshFullScreen() }
            }
        }
        refreshFullScreen()
        observeSubtitle()
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.screensDidSleepNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.stopWidgets() }
        }
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.sessionDidResignActiveNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.stopWidgets() }
        }
        DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name("com.apple.screenIsLocked"), object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.stopWidgets() }
        }
        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.placeOnBuiltInScreen() }
        }

        // Event-driven hover detection: nothing runs unless the pointer moves.
        let events: NSEvent.EventTypeMask = [.mouseMoved, .leftMouseDragged]
        let global = NSEvent.addGlobalMonitorForEvents(matching: events) { [weak self] _ in
            MainActor.assumeIsolated { self?.evaluatePointer() }
        }
        let local = NSEvent.addLocalMonitorForEvents(matching: events) { [weak self] event in
            MainActor.assumeIsolated { self?.evaluatePointer() }
            return event
        }
        monitors = [global, local].compactMap { $0 }

        let nowPlayingMonitor = NowPlayingMonitor { [weak self] in self?.playbackChanged($0) }
        self.nowPlayingMonitor = nowPlayingMonitor
        if behavior.musicPlayerOn { nowPlayingMonitor.startFresh() }
    }

    /// Activates the app playing the song, or reopens its window if it has none; running
    /// apps are not relaunched. Does nothing when the source is unknown or not installed.
    private func openSource() {
        guard let id = behavior.nowPlaying?.sourceBundleIdentifier,
              let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) else { return }
        let title = behavior.nowPlaying?.title
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        configuration.addsToRecentItems = false
        NSWorkspace.shared.openApplication(at: url, configuration: configuration) { _, error in
            guard error == nil, id == SafariTab.bundleIdentifier, let title else { return }
            SafariTabSelector.select(title: title)
        }
    }

    /// Follows the music player switch: off stops the adapter, on starts it afresh.
    private func observeMusicPlayer() {
        let on = withObservationTracking {
            AppSettings.shared.musicPlayer
        } onChange: { [weak self] in
            Task { @MainActor in self?.observeMusicPlayer() }
        }
        guard on != behavior.musicPlayerOn else { return }
        behavior.musicPlayerOn = on
        if !on {
            resumeFlow.cancel()
            stopResuming()
        }
        if on {
            nowPlayingMonitor?.startFresh()
        } else {
            nowPlayingMonitor?.stopWithoutWaiting()
        }
        syncModel()
        apply()
    }

    /// Follows the Mirror switch: resizes the Panel and holds it open briefly, as a size
    /// change does. Removing the widget hides the mirror.
    private func observeMirror() {
        let on = withObservationTracking {
            AppSettings.shared.mirror
        } onChange: { [weak self] in
            Task { @MainActor in self?.observeMirror() }
        }
        guard on != behavior.mirrorOn else { return }
        behavior.mirrorOn = on
        placeOnBuiltInScreen()
        syncModel()
        apply()
    }

    /// Follows the Calendar switch: resizes the Panel and holds it open briefly. Removing the
    /// widget drops its events; adding it starts nothing (the sync loads only if access was given).
    private func observeCalendar() {
        let on = withObservationTracking {
            AppSettings.shared.calendar
        } onChange: { [weak self] in
            Task { @MainActor in self?.observeCalendar() }
        }
        guard on != behavior.calendarOn else { return }
        behavior.calendarOn = on
        placeOnBuiltInScreen()
        syncModel()
        apply()
    }

    /// Follows the Pomodoro switch: resizes the Panel and holds it open briefly. Removing the
    /// widget resets the timer and stops its ticking; adding it starts nothing.
    private func observePomodoro() {
        let on = withObservationTracking {
            AppSettings.shared.pomodoro
        } onChange: { [weak self] in
            Task { @MainActor in self?.observePomodoro() }
        }
        guard on != behavior.pomodoroOn else { return }
        behavior.pomodoroOn = on
        if !on { model.pomodoro.stop() }
        placeOnBuiltInScreen()
        syncModel()
        apply()
    }

    /// Follows the Clipboard notes switch: resizes the Panel and holds it open briefly. Removing
    /// the widget keeps the notes; adding it reads nothing, since only Paste reads the clipboard.
    private func observeClipboardNotes() {
        let on = withObservationTracking {
            AppSettings.shared.clipboardNotes
        } onChange: { [weak self] in
            Task { @MainActor in self?.observeClipboardNotes() }
        }
        guard on != behavior.clipboardNotesOn else { return }
        behavior.clipboardNotesOn = on
        placeOnBuiltInScreen()
        syncModel()
        apply()
    }

    /// Follows the Widget order in Settings. Only the columns move; the Panel's size does not change.
    private func observeWidgetOrder() {
        let order = withObservationTracking {
            AppSettings.shared.widgetOrder
        } onChange: { [weak self] in
            Task { @MainActor in self?.observeWidgetOrder() }
        }
        guard order != behavior.widgetOrder else { return }
        behavior.widgetOrder = order
        syncModel()
    }

    /// Looks up the lyrics when the song changes, only while the subtitle is below the Notch. A
    /// result for a song that has since changed is dropped.
    private func updateLyrics() {
        guard behavior.subtitlePlacement == .below, let track = behavior.nowPlaying, track.artist != nil else {
            lyricsTask?.cancel()
            lyricsTask = nil
            lyricsKey = nil
            assign(\.lyrics, nil)
            return
        }
        let key = LyricsService.key(for: track)
        guard key != lyricsKey else { return }
        lyricsKey = key
        lyricsTask?.cancel()
        assign(\.lyrics, nil)
        lyricsTask = Task { [weak self] in
            let found = await LyricsService.shared.lyrics(for: track)
            guard let self, !Task.isCancelled, self.lyricsKey == key else { return }
            self.assign(\.lyrics, found)
        }
    }

    /// Hides the notch while the setting is on, something plays, and another app's window covers
    /// the built-in screen. Checked when playing starts or stops, when the frontmost app or the
    /// Space changes, and when the setting changes; never while nothing changes.
    private func refreshFullScreen() {
        let hide = AppSettings.shared.hidesInFullScreen && behavior.nowPlaying?.isPlaying == true
            && FullScreenWatch.isCovered()
        guard hide != behavior.isSuppressed else { return }
        behavior.isSuppressed = hide
        syncModel()
        apply()
    }

    /// Re-checks when the setting changes, so turning the rule off shows the notch again.
    private func observeHidesInFullScreen() {
        withObservationTracking {
            _ = AppSettings.shared.hidesInFullScreen
        } onChange: { [weak self] in
            Task { @MainActor in
                self?.refreshFullScreen()
                self?.observeHidesInFullScreen()
            }
        }
    }

    /// Follows the subtitle setting. Only what the closed Panel draws changes, so the size stays.
    private func observeSubtitle() {
        let placement = withObservationTracking {
            AppSettings.shared.subtitle
        } onChange: { [weak self] in
            Task { @MainActor in self?.observeSubtitle() }
        }
        guard placement != behavior.subtitlePlacement else { return }
        behavior.subtitlePlacement = placement
        syncModel()
    }

    private func tapCalendar() {
        guard geometry != nil, behavior.runsCalendar else { return }
        model.calendar.tap()
    }

    private func toggleMirror() {
        // No geometry means the Panel is hidden; the camera must never run behind it.
        guard geometry != nil else { return }
        behavior.toggleMirror()
        syncModel()
    }

    /// Everything a click started stops: the mirror and the calendar's events. Used when the
    /// display sleeps, the screen locks, the user switches, or the built-in screen goes away.
    /// The Pomodoro is left out on purpose: it is a clock the user started, and only the user
    /// (pause or reset) or removing the widget stops it.
    private func stopWidgets() {
        behavior.hideMirror()
        model.calendar.stop()
        syncModel()
    }

    private func playbackChanged(_ nowPlaying: NowPlaying?) {
        let previous = behavior.nowPlaying
        let previousSong = behavior.lastSong
        behavior.playback(nowPlaying, at: now)
        if previous?.isPlaying != nowPlaying?.isPlaying { refreshFullScreen() }
        if let song = behavior.lastSong, song != previousSong { save(song) }
        if resumeFlow.isResuming {
            if resumeFlow.report(nowPlaying) { PlaybackCommander.send(.play) }
            stopResuming()
        }
        // A closed Panel shows nothing of the position; opening copies the latest to the model.
        if !behavior.isOpen, let previous, let nowPlaying,
           nowPlaying.differsFromOnlyInPosition(previous) { return }
        syncModel()
        // PanelController only wakes when nextChange changes; the 3 s after pausing start here.
        apply()
    }

    /// Copies what the behavior decided into the model the views draw. Assignments are
    /// skipped when nothing changed, so views are only redrawn for real changes.
    private func syncModel() {
        assign(\.isOpen, behavior.isOpen)
        assign(\.idle, behavior.idle)
        assign(\.content, behavior.content)
        assign(\.isPlaying, behavior.nowPlaying?.isPlaying == true)
        assign(\.animatesProgress, behavior.animatesProgress)
        assign(\.mirrorOn, behavior.mirrorOn)
        assign(\.calendarOn, behavior.calendarOn)
        assign(\.pomodoroOn, behavior.pomodoroOn)
        assign(\.clipboardNotesOn, behavior.clipboardNotesOn)
        assign(\.widgetOrder, behavior.widgetOrder)
        assign(\.section, behavior.section)
        // The one place the calendar loads and drops, so closing the Panel and removing the
        // widget both end here. Opening with access already given reads today's events.
        if calendarRuns != behavior.runsCalendar {
            calendarRuns = behavior.runsCalendar
            if calendarRuns { model.calendar.panelOpened() } else { model.calendar.stop() }
        }
        // The one place the camera starts and stops, so every way of clearing it ends here.
        // Only on a change, so a camera that failed is not retried by every later sync.
        if model.showsMirror != behavior.showsMirror {
            model.showsMirror = behavior.showsMirror
            if behavior.showsMirror { model.camera.start() } else { model.camera.stop() }
        }
        assign(\.showsBesideNotch, behavior.showsBesideNotch)
        assign(\.subtitlePlacement, behavior.subtitlePlacement)
        assign(\.subtitle, behavior.subtitle)
        updateLyrics()
        let artwork = behavior.nowPlaying?.artwork
        if artwork != shownArtwork {
            shownArtwork = artwork
            model.artwork = artwork.flatMap { NSImage(data: $0) }
        }
        let song = youTubeMusicURL == nil ? nil : behavior.resumableSong
        assign(\.resumableSong, song)
        assign(\.isResuming, resumeFlow.isResuming)
        if song?.artwork != shownResumableArtwork {
            shownResumableArtwork = song?.artwork
            model.resumableArtwork = song?.artwork.flatMap { NSImage(data: $0) }
        }
    }

    private static func installedYouTubeMusic() -> URL? {
        NSWorkspace.shared.urlForApplication(withBundleIdentifier: LastSong.youTubeMusicBundleIdentifier)
    }

    /// Writes off the main thread, in order; only called when the song itself changed.
    private func save(_ song: LastSong) {
        let file = Self.lastSongFile
        Self.saveQueue.async { LastSong.save(song, to: file) }
    }

    /// Opens YouTube Music without taking focus; it continues what it remembers. Once it
    /// reports paused, `playbackChanged` sends play (once). The app has no URL scheme or
    /// other way to be told to play, so that report is all there is to act on.
    private func resume() {
        guard let url = youTubeMusicURL, resumeFlow.begin(at: now) else { return }
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = false
        configuration.addsToRecentItems = false
        NSWorkspace.shared.openApplication(at: url, configuration: configuration) { [weak self] _, error in
            guard error != nil else { return }
            Task { @MainActor in
                self?.resumeFlow.openFailed()
                self?.stopResuming()
            }
        }
        scheduleResumeTimeout()
        syncModel()
    }

    private func scheduleResumeTimeout() {
        resumeTimeout?.cancel()
        guard let due = resumeFlow.due else { return }
        resumeTimeout = Task { [weak self] in
            try? await Task.sleep(for: .seconds(max(0, due - (self?.now ?? due))))
            guard !Task.isCancelled, let self else { return }
            // The sleep runs on the continuous clock, `now` on uptime: after Mac sleep the
            // task can wake before `due`, so end the resume at no earlier than `due`.
            self.resumeFlow.time(passesTo: max(self.now, due))
            self.stopResuming()
        }
    }

    /// Brings the model in line after the flow may have ended, and drops the timeout.
    private func stopResuming() {
        if !resumeFlow.isResuming {
            resumeTimeout?.cancel()
            resumeTimeout = nil
        }
        syncModel()
    }

    private func assign<Value: Equatable>(_ path: ReferenceWritableKeyPath<PanelModel, Value>,
                                          _ value: Value) {
        if model[keyPath: path] != value { model[keyPath: path] = value }
    }

    /// Hands the saved Idle view choice to the behavior, and the Style to the model, now and
    /// after every change.
    private func observeAppearance() {
        let (idle, style) = withObservationTracking {
            (AppSettings.shared.idle, AppSettings.shared.style)
        } onChange: { [weak self] in
            Task { @MainActor in self?.observeAppearance() }
        }
        behavior.idle = idle
        model.style = style
        // The offered song depends on the Idle view, so the model must catch up now.
        syncModel()
    }

    /// Resizes the Panel as its size changes in Settings, and holds it open briefly.
    private func observePanelSize() {
        // Reading panelSize is what subscribes to it; its value is read again in `placeOnBuiltInScreen`.
        let (_, showing) = withObservationTracking {
            (AppSettings.shared.panelSize, AppSettings.shared.isHoldingPanelOpen)
        } onChange: { [weak self] in
            Task { @MainActor in self?.observePanelSize() }
        }
        placeOnBuiltInScreen()
        guard behavior.heldOpen != showing else { return }
        behavior.heldOpen = showing
        evaluatePointer()
    }

    private func placeOnBuiltInScreen() {
        let builtIn = NSScreen.screens.first { screen in
            let key = NSDeviceDescriptionKey("NSScreenNumber")
            guard let id = screen.deviceDescription[key] as? CGDirectDisplayID else { return false }
            return CGDisplayIsBuiltin(id) != 0
        }
        guard let screen = builtIn else {
            geometry = nil
            reset()
            stopWidgets()
            window.orderOut(nil)
            return
        }

        var notchSize = CGSize(width: 180, height: 32)
        if let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea {
            notchSize = CGSize(width: screen.frame.width - left.width - right.width,
                               height: screen.safeAreaInsets.top)
        }
        let openSize = AppSettings.shared.panelSize.openSize(widgets: widgets)
        let new = PanelGeometry(screen: screen.frame, notchSize: notchSize, openSize: openSize)
        // Screen notifications arrive for many reasons; leave an unchanged Panel alone.
        if new == geometry && window.isVisible { return }

        // A new size alone leaves the Panel as it is; a new place closes it.
        let onlyResized = new.notch == geometry?.notch && window.isVisible
        geometry = new
        if !onlyResized { reset() }
        assign(\.notchSize, notchSize)
        assign(\.panelSize, AppSettings.shared.panelSize)
        assign(\.openSize, openSize)
        window.setFrame(new.open, display: true)
        window.orderFrontRegardless()
        // The pointer may be resting on the new Notch without moving.
        evaluatePointer()
    }

    /// The Widgets that are added, which decide the Panel's width.
    private var widgets: Set<Widget> {
        var added = Set<Widget>()
        if behavior.mirrorOn { added.insert(.mirror) }
        if behavior.calendarOn { added.insert(.calendar) }
        if behavior.pomodoroOn { added.insert(.pomodoro) }
        if behavior.clipboardNotesOn { added.insert(.clipboardNotes) }
        return added
    }

    /// Closes the Panel and forgets any pending change.
    private func reset() {
        behavior.reset()
        apply()
    }

    private var now: Double { ProcessInfo.processInfo.systemUptime }

    /// Looks at the pointer, or only lets time pass when there is no geometry (no built-in
    /// screen), so a wake still reaches `apply()` and the state never goes stale.
    private func evaluatePointer() {
        if let geometry {
            let hovering = geometry.isHovering(NSEvent.mouseLocation, isOpen: behavior.isOpen)
            behavior.pointer(overPanel: hovering, at: now)
            // The area follows the pill's current width, so a pill that widens under the pointer
            // stays under it.
            pointerOnSideControls = !behavior.isOpen
                && SideLayout.sideRect(notch: geometry.notch, scale: model.scale, expanded: model.sideHovered)
                    .contains(NSEvent.mouseLocation)
        } else {
            behavior.time(passesTo: now)
            pointerOnSideControls = false
        }
        assign(\.sideHovered, pointerOnSideControls)
        apply()
    }

    /// Shows the behavior's result and sleeps until its next change; no polling.
    /// Does nothing when neither the result nor the next change differs from last time,
    /// so a stream of mouse moves costs only a rectangle test.
    private func apply() {
        // Open, the window takes the mouse. Closed, it takes it only over the side controls, so
        // the rest of the top of the screen still gets its clicks.
        let ignores = !(behavior.isOpen || (pointerOnSideControls && behavior.showsBesideNotch))
        if window.ignoresMouseEvents != ignores { window.ignoresMouseEvents = ignores }
        // Opening or closing is the moment the model catches up with what was skipped.
        if behavior.isOpen && !model.isOpen { youTubeMusicURL = Self.installedYouTubeMusic() }
        if model.isOpen != behavior.isOpen || model.showsBesideNotch != behavior.showsBesideNotch {
            syncModel()
        }
        let due = behavior.nextChange
        guard due != scheduledDue else { return }
        wake?.cancel()
        wake = nil
        scheduledDue = due
        guard let due else { return }
        wake = Task { [weak self] in
            try? await Task.sleep(for: .seconds(max(0, due - (self?.now ?? due))))
            guard !Task.isCancelled, let self else { return }
            self.scheduledDue = nil
            // Re-check the pointer: it may be resting still after the Panel opened or closed.
            self.evaluatePointer()
        }
    }
}
