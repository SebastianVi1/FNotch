import Foundation
import Testing
@testable import FNotchCore

private let sample = """
[ar:Someone]
[00:01.50] First line
[00:04.00] Second line
[00:04.00][00:20.00] Repeated chorus
[01:00] Minute mark

[01:10.00]
"""

@Test func lrcLinesGetTheirStartTimes() throws {
    let lyrics = try #require(SyncedLyrics(lrc: sample))
    #expect(lyrics.lines.map(\.time) == [1.5, 4, 4, 20, 60, 70])
    #expect(lyrics.lines.map(\.text) == ["First line", "Second line", "Repeated chorus", "Repeated chorus", "Minute mark", ""])
}

@Test func theLineShownIsTheLastOneThatHasStarted() throws {
    let lyrics = try #require(SyncedLyrics(lrc: sample))
    #expect(lyrics.line(at: 0) == nil)
    #expect(lyrics.line(at: 1.5) == "First line")
    #expect(lyrics.line(at: 3.9) == "First line")
    #expect(lyrics.line(at: 4) == "Repeated chorus")
    #expect(lyrics.line(at: 30) == "Repeated chorus")
}

@Test func anInstrumentalBreakShowsNoWords() throws {
    let lyrics = try #require(SyncedLyrics(lrc: sample))
    #expect(lyrics.line(at: 75) == nil)
}

@Test func textWithoutTimesIsNotLyrics() {
    #expect(SyncedLyrics(lrc: "just words\n[ti:Title]") == nil)
}

@Test func theLookupResponseGivesItsSyncedLyrics() {
    let json = #"{"id": 1, "syncedLyrics": "[00:02.00] Hello", "plainLyrics": "Hello"}"#
    #expect(SyncedLyrics.fromLRCLIB(Data(json.utf8))?.line(at: 2) == "Hello")
}

@Test func theFirstSearchResultWithSyncedLyricsIsUsed() {
    let json = #"[{"syncedLyrics": null}, {"syncedLyrics": "[00:03.00] Found"}, {"syncedLyrics": "[00:01.00] Other"}]"#
    #expect(SyncedLyrics.firstFromLRCLIBSearch(Data(json.utf8))?.line(at: 3) == "Found")
    #expect(SyncedLyrics.firstFromLRCLIBSearch(Data("[]".utf8)) == nil)
}

@Test func aLookupWithoutSyncedLyricsGivesNothing() {
    #expect(SyncedLyrics.fromLRCLIB(Data(#"{"plainLyrics": "Hello"}"#.utf8)) == nil)
    #expect(SyncedLyrics.fromLRCLIB(Data("not json".utf8)) == nil)
}
