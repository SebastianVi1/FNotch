import Foundation

/// The last song the YouTube Music desktop app reported, kept so the Idle view can offer to
/// resume it. Only that app is remembered: resuming asks it to continue whatever it
/// remembers, which is not necessarily this exact song.
public struct LastSong: Codable, Equatable, Sendable {
    /// Bundle identifier of the YouTube Music desktop app (th-ch).
    public static let youTubeMusicBundleIdentifier = "com.github.th-ch.youtube-music"

    public var title: String
    public var artist: String?
    /// Encoded image bytes (JPEG or PNG); nil until the player supplies them.
    public var artwork: Data?

    public init(title: String, artist: String? = nil, artwork: Data? = nil) {
        self.title = title
        self.artist = artist
        self.artwork = artwork
    }

    /// Succeeds only for what YouTube Music reports.
    public init?(_ nowPlaying: NowPlaying) {
        guard nowPlaying.bundleIdentifier == Self.youTubeMusicBundleIdentifier else { return nil }
        self.init(title: nowPlaying.title, artist: nowPlaying.artist, artwork: nowPlaying.artwork)
    }

    public var artistText: String { artist ?? NowPlaying.unknownArtist }

    /// Reads the saved song; a missing or unreadable file means no song.
    public static func load(from file: URL) -> LastSong? {
        guard let data = try? Data(contentsOf: file) else { return nil }
        return try? JSONDecoder().decode(LastSong.self, from: data)
    }

    /// Writes `song` to `file`, creating its folder. Failures are ignored: losing the saved
    /// song costs only a suggestion.
    public static func save(_ song: LastSong, to file: URL) {
        guard let data = try? JSONEncoder().encode(song) else { return }
        try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: file, options: .atomic)
    }
}
