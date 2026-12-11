import Foundation

/// What the player reports right now. Absent fields stay nil so the UI can show placeholders.
public struct NowPlaying: Equatable, Sendable {
    public static let unknownArtist = "Unknown artist"

    public var title: String
    public var artist: String?
    public var album: String?
    /// Encoded image bytes (JPEG or PNG) as the player supplied them; nil until they arrive.
    public var artwork: Data?
    public var isPlaying: Bool
    public var bundleIdentifier: String?
    /// The app that owns the process in `bundleIdentifier`, when that is a helper.
    public var parentBundleIdentifier: String?
    /// Where the player was in the track, as last reported; nil when it did not say.
    public var playhead: Playhead?

    public init(title: String, artist: String? = nil, album: String? = nil, artwork: Data? = nil,
                isPlaying: Bool = true, bundleIdentifier: String? = nil, playhead: Playhead? = nil,
                parentBundleIdentifier: String? = nil) {
        self.parentBundleIdentifier = parentBundleIdentifier
        self.playhead = playhead
        self.title = title
        self.artist = artist
        self.album = album
        self.artwork = artwork
        self.isPlaying = isPlaying
        self.bundleIdentifier = bundleIdentifier
    }

    /// The app the user knows as the source, for bringing it to the front. Safari plays
    /// through a helper (com.apple.WebKit.GPU), whose parent is the app the user knows.
    public var sourceBundleIdentifier: String? {
        [parentBundleIdentifier, bundleIdentifier].lazy.compactMap { $0 }
            .first { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    /// True when `other` is the same track in the same state and only the reported position
    /// differs, which says nothing a closed Panel needs to show.
    public func differsFromOnlyInPosition(_ other: NowPlaying) -> Bool {
        var same = other
        same.playhead = playhead
        return same == self && other.playhead != playhead
    }

    public var artistText: String { artist ?? Self.unknownArtist }

    /// Length of the track in seconds; nil when the player did not report a usable one.
    public var durationSeconds: Double? { playhead?.durationSeconds }

    /// Seconds played at `now`: moving while playing, frozen while paused.
    public func elapsedSeconds(at now: Date) -> Double? {
        playhead?.elapsedSeconds(at: now, isPlaying: isPlaying)
    }

    /// How far into the track `now` is, from 0 to 1; nil when the length is unknown.
    public func progress(at now: Date) -> Double? {
        guard let duration = durationSeconds, let elapsed = elapsedSeconds(at: now) else { return nil }
        return elapsed / duration
    }
}

/// A position in the track, valid at a moment, so the bar can be drawn at any later time
/// without asking the player again.
public struct Playhead: Equatable, Sendable {
    var durationMicros: Double
    var elapsedMicros: Double
    /// Unix epoch microseconds at which `elapsedMicros` was true.
    var stampMicros: Double?
    var rate: Double

    public var durationSeconds: Double? { durationMicros > 0 ? durationMicros / 1e6 : nil }

    /// Seconds played at `now`. The position is known even when the player gave no duration
    /// (then 0); it is capped at the duration only when there is one.
    func elapsedSeconds(at now: Date, isPlaying: Bool) -> Double? {
        var elapsed = elapsedMicros
        if isPlaying, let stampMicros {
            elapsed += (now.timeIntervalSince1970 * 1e6 - stampMicros) * (rate > 0 ? rate : 1)
        }
        let capped = durationMicros > 0 ? min(elapsed, durationMicros) : elapsed
        return max(capped, 0) / 1e6
    }
}

/// What the buttons ask the player to do.
public enum PlaybackCommand: Sendable {
    /// There is no toggle: Safari's supported commands are play and pause (no toggle), so the
    /// adapter rejects a toggle sent to it. The button sends `play` or `pause` by state.
    case previous, pause, next
    /// Goes to whichever app the system picks. The button sends it when paused; the resume
    /// flow sends it only when a report showed the app that should get it paused (see `ResumeFlow`).
    case play

    /// The adapter's `send` command and the number it gives this action.
    public var adapterArguments: [String] {
        switch self {
        case .previous: ["send", "5"]
        case .pause: ["send", "1"]
        case .next: ["send", "4"]
        case .play: ["send", "0"]
        }
    }
}

/// Turns the bytes the adapter prints on stdout into what is playing.
///
/// The adapter prints one JSON object per line: either everything ("diff": false) or only the
/// keys that changed ("diff": true, a null value meaning the key went away). Feed it whatever
/// chunks the pipe delivers; lines may be split or joined arbitrarily. Anything it cannot
/// understand is skipped, so a broken adapter reads as nothing playing.
public struct NowPlayingStream {
    public private(set) var nowPlaying: NowPlaying?

    private let maxLineBytes: Int
    private var buffer = Data()
    private var discardingOverlongLine = false
    private var fields = Fields()

    public init(maxLineBytes: Int = 32 * 1024 * 1024) {
        self.maxLineBytes = maxLineBytes
    }

    public mutating func feed(_ chunk: Data) {
        var rest = chunk[...]
        while let newline = rest.firstIndex(of: 0x0A) {
            let head = rest[rest.startIndex..<newline]
            rest = rest[rest.index(after: newline)...]
            if discardingOverlongLine {
                discardingOverlongLine = false
                continue
            }
            if buffer.count + head.count > maxLineBytes {
                buffer.removeAll()
                continue
            }
            if buffer.isEmpty {
                apply(line: head)
            } else {
                buffer.append(contentsOf: head)
                apply(line: buffer[...])
                buffer.removeAll()
            }
        }
        guard !discardingOverlongLine else { return }
        if buffer.count + rest.count > maxLineBytes {
            buffer.removeAll()
            discardingOverlongLine = true
        } else {
            buffer.append(contentsOf: rest)
        }
    }

    private mutating func apply(line: Data) {
        guard let object = (try? JSONSerialization.jsonObject(with: line)) as? [String: Any],
              let payload = object["payload"] as? [String: Any] else { return }
        let isDiff = object["diff"] as? Bool ?? false
        if !isDiff { fields = Fields() }
        fields.apply(payload)
        nowPlaying = fields.nowPlaying
    }

    private struct Fields {
        var title: String?
        var artist: String?
        var album: String?
        var artwork: Data?
        var playing: Bool?
        var bundleIdentifier: String?
        var parentBundleIdentifier: String?
        var durationMicros: Double?
        var elapsedMicros: Double?
        var stampMicros: Double?
        var rate: Double?

        mutating func apply(_ payload: [String: Any]) {
            for (key, value) in payload {
                switch key {
                case "parentApplicationBundleIdentifier": parentBundleIdentifier = value as? String
                case "title": title = value as? String
                case "artist": artist = value as? String
                case "album": album = value as? String
                case "bundleIdentifier": bundleIdentifier = value as? String
                case "durationMicros": durationMicros = (value as? NSNumber)?.doubleValue
                case "elapsedTimeMicros": elapsedMicros = (value as? NSNumber)?.doubleValue
                case "timestampEpochMicros": stampMicros = (value as? NSNumber)?.doubleValue
                case "playbackRate": rate = (value as? NSNumber)?.doubleValue
                case "playing": playing = value as? Bool
                case "artworkData": artwork = (value as? String).flatMap { Data(base64Encoded: $0) }
                default: break
                }
            }
        }

        var nowPlaying: NowPlaying? {
            guard let title = Self.present(title) else { return nil }
            return NowPlaying(title: title, artist: Self.present(artist), album: Self.present(album),
                              artwork: artwork, isPlaying: playing ?? false,
                              bundleIdentifier: bundleIdentifier, playhead: playhead,
                              parentBundleIdentifier: parentBundleIdentifier)
        }

        private var playhead: Playhead? {
            // A position is useful on its own (lyrics need it); the duration is optional.
            guard let elapsedMicros else { return nil }
            return Playhead(durationMicros: durationMicros ?? 0, elapsedMicros: elapsedMicros,
                            stampMicros: stampMicros, rate: rate ?? 1)
        }

        private static func present(_ text: String?) -> String? {
            guard let text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
            return text
        }
    }
}
