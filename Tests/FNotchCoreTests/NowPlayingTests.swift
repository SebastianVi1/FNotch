import Foundation
import Testing
@testable import FNotchCore

private func line(_ json: String) -> Data { Data((json + "\n").utf8) }

private func full(_ payload: String) -> Data {
    line(#"{"type":"data","diff":false,"payload":\#(payload)}"#)
}

private func diff(_ payload: String) -> Data {
    line(#"{"type":"data","diff":true,"payload":\#(payload)}"#)
}

private let spotify = #"{"bundleIdentifier":"com.spotify.client","playing":true,"title":"Thirteen","artist":"Big Star","album":"One Record"}"#

@Test func aFullUpdateReportsTheTrack() {
    var stream = NowPlayingStream()
    stream.feed(full(spotify))
    #expect(stream.nowPlaying?.title == "Thirteen")
    #expect(stream.nowPlaying?.artist == "Big Star")
    #expect(stream.nowPlaying?.isPlaying == true)
    #expect(stream.nowPlaying?.bundleIdentifier == "com.spotify.client")
}

@Test func anEmptyPayloadMeansNothingIsPlaying() {
    var stream = NowPlayingStream()
    stream.feed(full(spotify))
    stream.feed(full("{}"))
    #expect(stream.nowPlaying == nil)
}

@Test func aDiffChangesOnlyTheKeysItNames() {
    var stream = NowPlayingStream()
    stream.feed(full(spotify))
    stream.feed(diff(#"{"playing":false}"#))
    #expect(stream.nowPlaying?.title == "Thirteen")
    #expect(stream.nowPlaying?.isPlaying == false)
}

@Test func aNullInADiffRemovesTheKey() {
    var stream = NowPlayingStream()
    stream.feed(full(spotify))
    stream.feed(diff(#"{"artist":null}"#))
    #expect(stream.nowPlaying?.title == "Thirteen")
    #expect(stream.nowPlaying?.artist == nil)
}

@Test func aFullUpdateForANewTrackDropsEverythingFromTheOldOne() {
    var stream = NowPlayingStream()
    stream.feed(full(#"{"bundleIdentifier":"a","playing":true,"title":"Old","artist":"X","artworkData":"AQID"}"#))
    stream.feed(full(#"{"bundleIdentifier":"a","playing":true,"title":"New"}"#))
    #expect(stream.nowPlaying?.title == "New")
    #expect(stream.nowPlaying?.artist == nil)
    #expect(stream.nowPlaying?.artwork == nil)
}

@Test func artworkIsDecodedFromBase64AndMayArriveLater() {
    var stream = NowPlayingStream()
    stream.feed(full(spotify))
    #expect(stream.nowPlaying?.artwork == nil)
    stream.feed(diff(#"{"artworkData":"AQID","artworkMimeType":"image/jpeg"}"#))
    #expect(stream.nowPlaying?.artwork == Data([1, 2, 3]))
}

@Test func missingOrBlankFieldsGetPlaceholderText() {
    var stream = NowPlayingStream()
    stream.feed(full(#"{"bundleIdentifier":"a","playing":true,"title":"Song","artist":"  "}"#))
    #expect(stream.nowPlaying?.artist == nil)
    #expect(stream.nowPlaying?.artistText == "Unknown artist")
}

@Test func aLineSplitAcrossReadsIsHandledOnceComplete() {
    var stream = NowPlayingStream()
    let bytes = full(spotify)
    stream.feed(bytes.prefix(30))
    #expect(stream.nowPlaying == nil)
    stream.feed(bytes.dropFirst(30))
    #expect(stream.nowPlaying?.title == "Thirteen")
}

@Test func twoLinesInOneReadAreBothApplied() {
    var stream = NowPlayingStream()
    stream.feed(full(spotify) + diff(#"{"title":"Next"}"#))
    #expect(stream.nowPlaying?.title == "Next")
}

@Test func garbageLinesAreIgnoredAndLaterLinesStillWork() {
    var stream = NowPlayingStream()
    stream.feed(full(spotify))
    stream.feed(line("not json") + line("[1,2]") + line(#"{"type":"data","diff":true}"#) + line(#"{"payload":5}"#))
    #expect(stream.nowPlaying?.title == "Thirteen")
    stream.feed(diff(#"{"title":"Next"}"#))
    #expect(stream.nowPlaying?.title == "Next")
}

@Test func anOverlongLineIsDiscardedWithoutLosingTheNextOne() {
    var stream = NowPlayingStream(maxLineBytes: 100)
    stream.feed(Data(repeating: UInt8(ascii: "x"), count: 500))
    stream.feed(Data("\n".utf8) + full(#"{"title":"Short","playing":true}"#))
    #expect(stream.nowPlaying?.title == "Short")
}

@Test func untitledMediaCountsAsNothingPlaying() {
    var stream = NowPlayingStream()
    stream.feed(full(#"{"bundleIdentifier":"a","playing":true}"#))
    #expect(stream.nowPlaying == nil)
}

@Test func aLineShapedLikeTheRealAdaptersIsUnderstood() {
    // Same keys as a real `mediaremote-adapter stream` line; all values are made up.
    let sample = ##"{"type":"data","diff":false,"payload":{"playbackRate":0,"album":"","elapsedTime":12.5,"timestamp":"2026-01-01T00:00:00Z","processIdentifier":100,"parentApplicationBundleIdentifier":"com.apple.Safari","bundleIdentifier":"com.apple.WebKit.GPU","playing":false,"title":"Example Video","artist":"Example Artist","duration":100}}"##
    var stream = NowPlayingStream()
    stream.feed(line(sample))
    #expect(stream.nowPlaying == NowPlaying(title: "Example Video", artist: "Example Artist",
                                            isPlaying: false, bundleIdentifier: "com.apple.WebKit.GPU"))
}

private func track(playing: Bool = true, title: String = "Thirteen", elapsed: Double = 1e6) -> NowPlaying {
    NowPlaying(title: title, isPlaying: playing,
               playhead: Playhead(durationMicros: 200e6, elapsedMicros: elapsed, stampMicros: 5e6, rate: 1))
}

@Test func aNewPositionAloneIsAPositionOnlyChange() {
    #expect(track(elapsed: 2e6).differsFromOnlyInPosition(track(elapsed: 90e6)))
}

@Test func aPauseOrANewTrackIsNotAPositionOnlyChange() {
    #expect(!track().differsFromOnlyInPosition(track(playing: false)))
    #expect(!track().differsFromOnlyInPosition(track(title: "Another")))
}
