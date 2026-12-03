import Foundation
import Testing
@testable import FNotchCore

private let ytm = LastSong.youTubeMusicBundleIdentifier
private let art = Data([1, 2, 3])
private let newArt = Data([9, 9])

private func report(title: String = "Thirteen", artist: String? = "Big Star", art: Data? = nil,
                    playing: Bool = false, app: String? = ytm, position: Double? = nil) -> NowPlaying {
    NowPlaying(title: title, artist: artist, artwork: art, isPlaying: playing, bundleIdentifier: app,
               playhead: position.map { Playhead(durationMicros: 200e6, elapsedMicros: $0 * 1e6, stampMicros: nil, rate: 1) })
}

@Test func lastSongComesOnlyFromYouTubeMusic() {
    #expect(LastSong(report()) == LastSong(title: "Thirteen", artist: "Big Star"))
    #expect(LastSong(report(app: nil)) == nil)
    #expect(LastSong(report(app: "com.spotify.client")) == nil)
}

@Test func panelRemembersOnlyYouTubeMusic() {
    var panel = PanelBehavior()
    panel.playback(report(app: "com.spotify.client"))
    #expect(panel.lastSong == nil)
    panel.playback(report(app: nil))
    #expect(panel.lastSong == nil)
    panel.playback(report())
    #expect(panel.lastSong?.title == "Thirteen")
    panel.playback(report(title: "Other", app: "com.spotify.client"))
    panel.playback(nil)
    #expect(panel.lastSong?.title == "Thirteen")
}

@Test func lateArtIsAddedAndKeptForTheSameSong() {
    var panel = PanelBehavior()
    panel.playback(report())
    #expect(panel.lastSong?.artwork == nil)
    panel.playback(report(art: art))
    #expect(panel.lastSong?.artwork == art)
    panel.playback(report())
    #expect(panel.lastSong?.artwork == art)
    panel.playback(report(art: newArt))
    #expect(panel.lastSong?.artwork == newArt)
}

@Test func aDifferentSongNeverInheritsArt() {
    var panel = PanelBehavior()
    panel.playback(report(art: art))
    panel.playback(report(title: "September Gurls"))
    #expect(panel.lastSong == LastSong(title: "September Gurls", artist: "Big Star"))
    panel.playback(report(art: art))
    panel.playback(report(artist: "Cheap Trick"))
    #expect(panel.lastSong == LastSong(title: "Thirteen", artist: "Cheap Trick"))
    panel.playback(report(art: art))
    panel.playback(report(artist: nil))
    #expect(panel.lastSong?.artwork == nil)
}

@Test func positionOnlyUpdatesLeaveTheLastSongAlone() {
    var panel = PanelBehavior()
    panel.playback(report(art: art, position: 1))
    let saved = panel.lastSong
    panel.playback(report(art: art, position: 50))
    #expect(panel.lastSong == saved)
}

@Test func resumableSongOnlyWhileIdleAndPlayerOn() {
    var panel = PanelBehavior()
    #expect(panel.resumableSong == nil)
    panel.playback(report(playing: true))
    #expect(panel.resumableSong == nil)
    panel.playback(nil)
    #expect(panel.resumableSong?.title == "Thirteen")
    panel.musicPlayerOn = false
    #expect(panel.resumableSong == nil)
    #expect(panel.lastSong != nil)
    panel.playback(report(title: "Ignored"))
    #expect(panel.lastSong?.title == "Thirteen")
    panel.musicPlayerOn = true
    #expect(panel.lastSong?.title == "Thirteen")
    #expect(panel.resumableSong?.title == "Thirteen")
}

@Test func clockOnlyOffersNoSongButTheOtherChoicesDo() {
    var panel = PanelBehavior(idle: .clockOnly)
    panel.lastSong = LastSong(title: "Thirteen")
    #expect(panel.resumableSong == nil)
    panel.idle = .waveOnly
    #expect(panel.resumableSong?.title == "Thirteen")
    panel.idle = .clockAndWave
    #expect(panel.resumableSong?.title == "Thirteen")
}

@Test func resumableSongIsHiddenWhileSomethingIsShown() {
    var panel = PanelBehavior()
    panel.playback(report())
    #expect(panel.content != .idle)
    #expect(panel.resumableSong == nil)
}

// MARK: saving

private func tempFile() -> URL {
    FileManager.default.temporaryDirectory
        .appendingPathComponent("FNotchTests-\(UUID().uuidString)")
        .appendingPathComponent("nested/last-song.json")
}

private func cleanUp(_ file: URL) {
    try? FileManager.default.removeItem(at: file.deletingLastPathComponent().deletingLastPathComponent())
}

@Test func savedSongsComeBackAsTheyWere() {
    let file = tempFile()
    defer { cleanUp(file) }
    for song in [LastSong(title: "A"), LastSong(title: "A", artist: "B"),
                 LastSong(title: "A", artist: "B", artwork: art), LastSong(title: "A", artwork: art)] {
        LastSong.save(song, to: file)
        #expect(LastSong.load(from: file) == song)
    }
}

@Test func savingCreatesTheFolder() {
    let file = tempFile()
    defer { cleanUp(file) }
    LastSong.save(LastSong(title: "A"), to: file)
    #expect(FileManager.default.fileExists(atPath: file.path))
}

@Test func missingOrCorruptFilesGiveNoSong() throws {
    let file = tempFile()
    defer { cleanUp(file) }
    #expect(LastSong.load(from: file) == nil)
    try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
    try Data("not json".utf8).write(to: file)
    #expect(LastSong.load(from: file) == nil)
    try Data("{\"artist\":\"x\"}".utf8).write(to: file)
    #expect(LastSong.load(from: file) == nil)
}
