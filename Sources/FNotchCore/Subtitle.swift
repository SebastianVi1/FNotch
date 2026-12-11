/// Where the song's lyrics (or, without lyrics, its title and artist) show. Beside: the title and
/// artist inside the open Panel's top strip, next to the Notch (in place of the clock). Below: a
/// line under the closed Notch, following the lyrics as the song plays.
public enum SubtitlePlacement: String, CaseIterable, Sendable {
    case off
    case beside
    case below

    /// The name shown in Settings.
    public var title: String {
        switch self {
        case .off: "Off"
        case .beside: "Inside the notch, when open"
        case .below: "Lyrics below the notch, when closed"
        }
    }
}

extension NowPlaying {
    /// The title, then " — " and the artist when the player gave one. Nil when there is no title.
    public var subtitleLine: String? {
        let name = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return nil }
        guard let artist = artist?.trimmingCharacters(in: .whitespacesAndNewlines), !artist.isEmpty else {
            return name
        }
        return "\(name) — \(artist)"
    }
}
