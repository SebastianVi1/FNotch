/// Decides what to do while FNotch resumes YouTube Music from the Idle view, without touching
/// the system. The caller opens the app, feeds in what happens and does what it answers.
///
/// A play command goes to whichever app the system picks, so it is only ever sent when the
/// latest report is YouTube Music's own and paused, and at most once per resume.
public struct ResumeFlow: Sendable {
    public static let timeout = 20.0

    public private(set) var isResuming = false
    private var deadline = 0.0
    private var sentPlay = false

    public init() {}

    /// When the flow gives up if nothing else happens; nil when not resuming.
    public var due: Double? { isResuming ? deadline : nil }

    /// Starts resuming at `now`. False when one is already under way (the click is ignored).
    public mutating func begin(at now: Double) -> Bool {
        guard !isResuming else { return false }
        isResuming = true
        sentPlay = false
        deadline = now + Self.timeout
        return true
    }

    /// What the player reports now. True when the caller should send play.
    public mutating func report(_ nowPlaying: NowPlaying?) -> Bool {
        guard isResuming, let nowPlaying,
              nowPlaying.bundleIdentifier == LastSong.youTubeMusicBundleIdentifier else { return false }
        if nowPlaying.isPlaying {
            isResuming = false
            return false
        }
        guard !sentPlay else { return false }
        sentPlay = true
        return true
    }

    /// Opening the app failed.
    public mutating func openFailed() { isResuming = false }

    /// The music player was switched off.
    public mutating func cancel() { isResuming = false }

    public mutating func time(passesTo now: Double) {
        if isResuming, now >= deadline { isResuming = false }
    }
}
