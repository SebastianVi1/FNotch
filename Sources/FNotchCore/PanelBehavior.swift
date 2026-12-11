/// What the open Panel shows.
public enum PanelContent: Equatable, Sendable {
    /// Nothing is playing.
    case idle
    case nowPlaying(NowPlaying)
}

/// Decides when the Panel is open. Independent of the screen and the system: it is told
/// where the pointer is and what time it is, and reports the result.
public struct PanelBehavior: Sendable {
    public static let openDelay = 0.1
    public static let closeDelay = 0.3

    public private(set) var isOpen = false {
        didSet {
            if !isOpen {
                showsMirror = false
                section = .home
            }
        }
    }

    /// The section the open Panel shows. Every close returns it to Home, so reopening never
    /// lands on another section.
    public private(set) var section = PanelSection.home

    /// Shows a section; used by the navbar while the Panel is open.
    public mutating func show(_ section: PanelSection) {
        guard isOpen else { return }
        self.section = section
    }
    /// What the user chose the Idle view to show.
    public var idle = IdleChoice.clockAndWave
    public var showsClock: Bool { idle.showsClock }
    public var showsWave: Bool { idle.showsWave }
    private var pending: (opens: Bool, due: Double)?

    /// Keeps the Panel open wherever the pointer is, while the user resizes it in Settings.
    /// Letting go leaves it open until the pointer is seen elsewhere for the close delay.
    public var heldOpen = false {
        didSet {
            guard heldOpen, !oldValue else { return }
            isOpen = true
            pending = nil
        }
    }

    /// Whether the music player is on. When off, playback reports are ignored, so the Panel
    /// shows the Idle view and nothing shows beside the closed Notch. Turning it off forgets
    /// what was playing (and the 3 s after pausing); turning it on shows nothing until the
    /// next report.
    public var musicPlayerOn = true {
        didSet {
            guard musicPlayerOn != oldValue, !musicPlayerOn else { return }
            nowPlaying = nil
            hideAt = nil
        }
    }

    /// Whether the Mirror widget is added (the setting). Removing it hides the mirror.
    public var mirrorOn = false {
        didSet {
            if !mirrorOn { showsMirror = false }
        }
    }

    /// Whether the Mirror shows the live camera. Only asked for by a click while the Panel
    /// is open; every close clears it, so reopening never restores it.
    public private(set) var showsMirror = false

    public mutating func toggleMirror() {
        guard isOpen, mirrorOn else { return }
        showsMirror.toggle()
    }

    public mutating func hideMirror() { showsMirror = false }

    /// Whether the Calendar widget is added (the setting).
    public var calendarOn = false

    /// Whether the Calendar may hold events: only while the Panel is open and the widget is
    /// added. Closing the Panel or removing the widget ends it; nothing else is remembered.
    public var runsCalendar: Bool { isOpen && calendarOn }

    /// Whether the Pomodoro widget is added (the setting). Unlike the other widgets it does not
    /// depend on the Panel being open: the timer keeps running while the Panel is closed.
    public var pomodoroOn = false

    /// Whether the Clipboard notes widget is added (the setting). Its notes stay saved when it is
    /// removed. Nothing runs while it is shown: the clipboard is read only when the user presses Paste.
    public var clipboardNotesOn = false

    /// The order of the Widget columns, left to right (the setting).
    public var widgetOrder = Widget.allCases

    /// Where the title and artist show beside or below the closed Notch (the setting).
    public var subtitlePlacement = SubtitlePlacement.off

    /// True while the notch is hidden for a full-screen video: the Panel is closed and nothing
    /// shows beside the Notch. Set by the controller; see `FullScreenRule`.
    public var isSuppressed = false {
        didSet {
            guard isSuppressed else { return }
            pending = nil
            isOpen = false
        }
    }

    /// The subtitle for the current state: inside the open Panel (`.beside`), or below the
    /// closed Notch while the art shows (`.below`). Nil when it is off or nothing plays.
    public var subtitle: String? {
        switch subtitlePlacement {
        case .off: nil
        case .beside: isOpen ? nowPlaying?.subtitleLine : nil
        case .below: showsBesideNotch ? nowPlaying?.subtitleLine : nil
        }
    }

    /// When the state next changes if nothing else happens; nil when nothing is pending.
    /// Lets the caller sleep until then instead of polling.
    public var nextChange: Double? {
        [pending?.due, hideDeadline].compactMap { $0 }.min()
    }

    /// Art and equalizer show beside the closed Notch while something plays, and for
    /// `lingerAfterPausing` seconds after it pauses. The Panel shows the track itself when open.
    public static let lingerAfterPausing = 3.0
    public var showsBesideNotch: Bool {
        guard !isOpen, !isSuppressed, let nowPlaying else { return false }
        return nowPlaying.isPlaying || (hideAt.map { clock < $0 } ?? false)
    }

    /// The moment the art and equalizer next disappear, if that is still ahead.
    private var hideDeadline: Double? {
        guard showsBesideNotch, let hideAt, nowPlaying?.isPlaying == false else { return nil }
        return hideAt
    }

    /// Latest time the behavior was told; playback and the 3 s are judged against it.
    private var clock = 0.0
    /// When the art and equalizer stop, set when playing turns to paused.
    private var hideAt: Double?

    /// The Idle view when nothing is playing, otherwise the track.
    public var content: PanelContent {
        nowPlaying.map(PanelContent.nowPlaying) ?? .idle
    }

    public private(set) var nowPlaying: NowPlaying?

    /// The last song YouTube Music reported, kept across pauses, other apps and restarts
    /// (the caller loads and saves it).
    public var lastSong: LastSong?

    /// The song the Idle view offers to resume in the wave's place: only while the Idle view is
    /// shown with the wave (never with the clock alone) and the player is on.
    public var resumableSong: LastSong? {
        musicPlayerOn && idle.showsWave && content == .idle ? lastSong : nil
    }

    /// The progress bar moves only while the Panel is open and the track plays.
    public var animatesProgress: Bool { isOpen && nowPlaying?.isPlaying == true }

    public init(idle: IdleChoice = .clockAndWave, nowPlaying: NowPlaying? = nil) {
        self.idle = idle
        self.nowPlaying = nowPlaying
    }

    /// What the player reports now; nil when nothing is playing or it could not be read.
    /// `now` defaults to the latest time the behavior knows.
    public mutating func playback(_ report: NowPlaying?, at now: Double? = nil) {
        if let now { clock = max(clock, now) }
        guard musicPlayerOn else { return }
        // Messaging and call apps are not media: their reports count as nothing playing.
        let nowPlaying = MediaSources.shown(report)
        let wasPlaying = self.nowPlaying?.isPlaying == true
        switch nowPlaying?.isPlaying {
        case true?: hideAt = nil
        case false? where wasPlaying: hideAt = clock + Self.lingerAfterPausing
        case false?: break
        case nil: hideAt = nil
        }
        self.nowPlaying = nowPlaying
        if let nowPlaying, let song = LastSong(nowPlaying) { remember(song) }
    }

    /// Art can arrive after the title: the same song keeps the art it has until new art comes.
    /// A different song never inherits it.
    private mutating func remember(_ song: LastSong) {
        var song = song
        if let old = lastSong, old.title == song.title, old.artist == song.artist {
            song.artwork = song.artwork ?? old.artwork
        }
        if song != lastSong { lastSong = song }
    }

    /// Closes the Panel and forgets any pending open or close, as when the screen changes.
    /// What is playing, and the time left beside the Notch, are kept.
    public mutating func reset() {
        isOpen = heldOpen
        pending = nil
    }

    public mutating func pointer(overPanel: Bool, at now: Double) {
        time(passesTo: now)
        if heldOpen || isSuppressed { return }
        if overPanel == isOpen {
            pending = nil
        } else if pending == nil {
            pending = (overPanel, now + (overPanel ? Self.openDelay : Self.closeDelay))
        }
    }

    public mutating func time(passesTo now: Double) {
        clock = max(clock, now)
        if let pending, now >= pending.due {
            isOpen = pending.opens
            self.pending = nil
        }
    }
}
