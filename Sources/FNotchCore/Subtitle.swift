/// Where the song's title and artist show while the Panel is closed. Only the closed Panel
/// shows it: beside the Notch (in place of the equalizer) or on a line below the Notch.
public enum SubtitlePlacement: String, CaseIterable, Sendable {
    case off
    case beside
    case below

    /// The name shown in Settings.
    public var title: String {
        switch self {
        case .off: "Off"
        case .beside: "Beside the notch"
        case .below: "Below the notch"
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
