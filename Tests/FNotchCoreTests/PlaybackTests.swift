import Foundation
import Testing
@testable import FNotchCore

private func full(_ payload: String) -> Data {
    Data((#"{"type":"data","diff":false,"payload":\#(payload)}"# + "\n").utf8)
}

private func diff(_ payload: String) -> Data {
    Data((#"{"type":"data","diff":true,"payload":\#(payload)}"# + "\n").utf8)
}

/// A made-up 200 second track, 50 seconds in at epoch micros 1_000_000_000.
private let track = #"{"bundleIdentifier":"x.player","playing":true,"title":"Made Up","durationMicros":200000000,"elapsedTimeMicros":50000000,"timestampEpochMicros":1000000000000000,"playbackRate":1}"#

private func at(_ secondsAfterStamp: Double) -> Date {
    Date(timeIntervalSince1970: 1_000_000_000 + secondsAfterStamp)
}

private func progress(_ stream: NowPlayingStream, after seconds: Double) -> Double? {
    stream.nowPlaying?.progress(at: at(seconds))
}

@Test func progressAdvancesWithTheSuppliedTimeWhilePlaying() {
    var stream = NowPlayingStream()
    stream.feed(full(track))
    #expect(progress(stream, after: 0) == 0.25)
    #expect(progress(stream, after: 50) == 0.5)
}

@Test func progressStandsStillWhilePaused() {
    var stream = NowPlayingStream()
    stream.feed(full(track))
    stream.feed(diff(#"{"playing":false,"elapsedTimeMicros":60000000,"timestampEpochMicros":1000000010000000}"#))
    #expect(progress(stream, after: 10) == 0.3)
    #expect(progress(stream, after: 500) == 0.3)
}

@Test func progressFollowsAPlaybackRate() {
    var stream = NowPlayingStream()
    stream.feed(full(track))
    stream.feed(diff(#"{"playbackRate":2}"#))
    #expect(progress(stream, after: 25) == 0.5)
}

@Test func progressStaysWithinTheTrack() {
    var stream = NowPlayingStream()
    stream.feed(full(track))
    #expect(progress(stream, after: 10_000) == 1)
    #expect(progress(stream, after: -10_000) == 0)
}

@Test func progressIsUnknownWithoutADuration() {
    var stream = NowPlayingStream()
    stream.feed(full(#"{"bundleIdentifier":"x.player","playing":true,"title":"Made Up","elapsedTimeMicros":5}"#))
    #expect(progress(stream, after: 0) == nil)
    stream.feed(full(#"{"bundleIdentifier":"x.player","playing":true,"title":"Made Up","durationMicros":0,"elapsedTimeMicros":0}"#))
    #expect(progress(stream, after: 0) == nil)
}

@Test func aMissingTimestampFreezesProgressAtTheReportedPosition() {
    var stream = NowPlayingStream()
    stream.feed(full(#"{"bundleIdentifier":"x.player","playing":true,"title":"Made Up","durationMicros":100000000,"elapsedTimeMicros":10000000}"#))
    #expect(progress(stream, after: 30) == 0.1)
}

@Test func elapsedAndRemainingSecondsFollowTheSameClock() {
    var stream = NowPlayingStream()
    stream.feed(full(track))
    let playing = stream.nowPlaying
    #expect(playing?.elapsedSeconds(at: at(10)) == 60)
    #expect(playing?.durationSeconds == 200)
}

@Test func playPauseStopsAndStartsProgressAnimation() {
    var behavior = PanelBehavior()
    var stream = NowPlayingStream()
    stream.feed(full(track))
    behavior.playback(stream.nowPlaying)
    #expect(!behavior.animatesProgress)
    behavior.pointer(overPanel: true, at: 0)
    behavior.time(passesTo: 1)
    #expect(behavior.animatesProgress)
    stream.feed(diff(#"{"playing":false}"#))
    behavior.playback(stream.nowPlaying)
    #expect(!behavior.animatesProgress)
    stream.feed(diff(#"{"playing":true}"#))
    behavior.playback(stream.nowPlaying)
    behavior.pointer(overPanel: false, at: 2)
    behavior.time(passesTo: 3)
    #expect(!behavior.animatesProgress)
}

@Test func commandsAreSentAsTheAdapterNumbersThem() {
    #expect(PlaybackCommand.previous.adapterArguments == ["send", "5"])
    #expect(PlaybackCommand.pause.adapterArguments == ["send", "1"])
    #expect(PlaybackCommand.next.adapterArguments == ["send", "4"])
    #expect(PlaybackCommand.play.adapterArguments == ["send", "0"])
}
