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

    public init(title: String, artist: String? = nil, album: String? = nil, artwork: Data? = nil,
                isPlaying: Bool = true, bundleIdentifier: String? = nil) {
        self.title = title
        self.artist = artist
        self.album = album
        self.artwork = artwork
        self.isPlaying = isPlaying
        self.bundleIdentifier = bundleIdentifier
    }

    public var artistText: String { artist ?? Self.unknownArtist }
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

        mutating func apply(_ payload: [String: Any]) {
            for (key, value) in payload {
                switch key {
                case "title": title = value as? String
                case "artist": artist = value as? String
                case "album": album = value as? String
                case "bundleIdentifier": bundleIdentifier = value as? String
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
                              bundleIdentifier: bundleIdentifier)
        }

        private static func present(_ text: String?) -> String? {
            guard let text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
            return text
        }
    }
}
