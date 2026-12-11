import Testing
@testable import FNotchCore

@Test func aWhatsAppDesktopReportIsIgnored() {
    let report = NowPlaying(title: "Voice message", artist: "Ana", bundleIdentifier: "net.whatsapp.WhatsApp")
    #expect(MediaSources.isIgnored(report))
}

@Test func aHelperOfAMessagingAppIsIgnoredThroughItsParent() {
    let report = NowPlaying(title: "Call", artist: "Ana", bundleIdentifier: "com.example.helper",
                            parentBundleIdentifier: "com.apple.FaceTime")
    #expect(MediaSources.isIgnored(report))
}

@Test func aMusicAppIsShown() {
    let report = NowPlaying(title: "Song", artist: "Band", bundleIdentifier: "com.apple.Music")
    #expect(!MediaSources.isIgnored(report))
    #expect(MediaSources.shown(report) == report)
}

@Test func aBrowserTabCalledWhatsAppIsIgnoredOnlyWithoutAnArtist() {
    #expect(MediaSources.isIgnored(NowPlaying(title: "WhatsApp", artist: nil, bundleIdentifier: "com.apple.Safari")))
    #expect(!MediaSources.isIgnored(NowPlaying(title: "WhatsApp", artist: "A Band", bundleIdentifier: "com.apple.Safari")))
}

@Test func theBehaviorShowsNothingForAnIgnoredReport() {
    var behavior = PanelBehavior()
    behavior.playback(NowPlaying(title: "Voice message", artist: "Ana", bundleIdentifier: "net.whatsapp.WhatsApp"), at: 0)
    #expect(behavior.nowPlaying == nil)
    #expect(behavior.content == .idle)
    #expect(behavior.lastSong == nil)
}

@Test func theBehaviorShowsAMusicReport() {
    var behavior = PanelBehavior()
    behavior.playback(NowPlaying(title: "Song", artist: "Band", bundleIdentifier: "com.apple.Music"), at: 0)
    #expect(behavior.nowPlaying?.title == "Song")
}
