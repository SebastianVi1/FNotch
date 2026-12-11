import FNotchCore
import Foundation

/// Looks up synced lyrics for the song playing, from lrclib.net (free, no account). Each lookup
/// sends the song's title, artist, album and length, and nothing about the user. Only used when
/// the subtitle is set below the Notch. Results are kept for the session, including "none found".
@MainActor
final class LyricsService {
    static let shared = LyricsService()

    private var found: [String: SyncedLyrics] = [:]
    private var missing: Set<String> = []

    /// Identifies a song for the cache and for stale-result checks.
    static func key(for track: NowPlaying) -> String {
        "\(track.title)|\(track.artist ?? "")|\(track.album ?? "")|\(track.durationSeconds.map { Int($0.rounded()) } ?? 0)"
    }

    func lyrics(for track: NowPlaying) async -> SyncedLyrics? {
        let key = Self.key(for: track)
        if let cached = found[key] { return cached }
        if missing.contains(key) { return nil }
        guard let url = Self.url(for: track) else { return nil }
        var request = URLRequest(url: url, timeoutInterval: 10)
        request.setValue("FNotch", forHTTPHeaderField: "User-Agent")
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            let status = (response as? HTTPURLResponse)?.statusCode
            // The exact lookup misses when the player's title has extra words, such as
            // "(Official Video)", so a miss is retried as a search.
            var lyrics: SyncedLyrics?
            if status == 200 {
                lyrics = SyncedLyrics.fromLRCLIB(data)
            } else if status == 404 {
                lyrics = try await Self.search(for: track)
            } else {
                return nil
            }
            guard let lyrics else {
                missing.insert(key)
                return nil
            }
            found[key] = lyrics
            return lyrics
        } catch {
            // A failed request is not remembered, so the next change of song tries again.
            return nil
        }
    }

    private static func search(for track: NowPlaying) async throws -> SyncedLyrics? {
        guard let artist = track.artist, !artist.isEmpty else { return nil }
        var components = URLComponents(string: "https://lrclib.net/api/search")
        components?.queryItems = [URLQueryItem(name: "track_name", value: track.title),
                                  URLQueryItem(name: "artist_name", value: artist)]
        guard let url = components?.url else { return nil }
        var request = URLRequest(url: url, timeoutInterval: 10)
        request.setValue("FNotch", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return SyncedLyrics.firstFromLRCLIBSearch(data)
    }

    /// The lookup address. Needs an artist, which the service requires; without one there is no lookup.
    private static func url(for track: NowPlaying) -> URL? {
        guard let artist = track.artist, !artist.isEmpty else { return nil }
        var components = URLComponents(string: "https://lrclib.net/api/get")
        var items = [URLQueryItem(name: "track_name", value: track.title),
                     URLQueryItem(name: "artist_name", value: artist)]
        if let album = track.album, !album.isEmpty {
            items.append(URLQueryItem(name: "album_name", value: album))
        }
        if let duration = track.durationSeconds {
            items.append(URLQueryItem(name: "duration", value: String(Int(duration.rounded()))))
        }
        components?.queryItems = items
        return components?.url
    }
}
