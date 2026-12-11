/// Which playback reports the Panel shows. Messaging and call apps play sounds for chats, calls
/// and voice notes; those are not media, so their reports are treated as nothing playing.
public enum MediaSources {
    /// Bundle identifiers of messaging and call apps, matched exactly.
    public static let ignoredBundleIdentifiers: Set<String> = [
        "net.whatsapp.WhatsApp",
        "desktop.WhatsApp",
        "ru.keepcoder.Telegram",
        "com.apple.MobileSMS",
        "com.apple.FaceTime",
        "com.hnc.Discord",
        "com.tinyspeck.slackmacgap",
        "com.microsoft.teams2",
        "us.zoom.xos",
        "org.whispersystems.signal-desktop",
    ]

    /// Titles a browser reports for a messaging tab (WhatsApp Web and the like). Matched only
    /// when the report has no artist, since a song can be called anything.
    public static let ignoredBrowserTitles: Set<String> = [
        "WhatsApp", "WhatsApp Web", "Telegram", "Telegram Web", "Messenger", "Discord", "Slack", "Microsoft Teams",
    ]

    /// True when the report comes from a messaging or call app, or from a messaging tab.
    public static func isIgnored(_ track: NowPlaying) -> Bool {
        let sources = [track.bundleIdentifier, track.parentBundleIdentifier].compactMap { $0 }
        if sources.contains(where: ignoredBundleIdentifiers.contains) { return true }
        return track.artist == nil && ignoredBrowserTitles.contains(track.title)
    }

    /// The report the Panel shows: nil when it is ignored.
    public static func shown(_ track: NowPlaying?) -> NowPlaying? {
        guard let track, !isIgnored(track) else { return nil }
        return track
    }
}
