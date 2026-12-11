import Foundation

/// Lyrics with the time each line starts, as LRC text gives them.
public struct SyncedLyrics: Equatable, Sendable {
    public struct Line: Equatable, Sendable {
        /// Seconds into the song when the line starts.
        public let time: Double
        public let text: String

        public init(time: Double, text: String) {
            self.time = time
            self.text = text
        }
    }

    /// The lines, earliest first.
    public let lines: [Line]

    public init(lines: [Line]) {
        self.lines = lines.sorted { $0.time < $1.time }
    }

    /// Reads LRC text: each line starts with one or more "[mm:ss.xx]" tags, then the words.
    /// Other tags, such as "[ar:Artist]", are skipped. Nil when no line has a time.
    public init?(lrc: String) {
        var lines: [Line] = []
        for raw in lrc.split(whereSeparator: \.isNewline) {
            var rest = raw
            var times: [Double] = []
            while rest.hasPrefix("["), let close = rest.firstIndex(of: "]") {
                let tag = rest[rest.index(after: rest.startIndex)..<close]
                if let time = Self.time(from: tag) { times.append(time) }
                rest = rest[rest.index(after: close)...]
            }
            let text = rest.trimmingCharacters(in: .whitespaces)
            lines += times.map { Line(time: $0, text: text) }
        }
        guard !lines.isEmpty else { return nil }
        self.init(lines: lines)
    }

    /// Reads the response of lrclib.net's lookup: the "syncedLyrics" text. Nil when there is none.
    public static func fromLRCLIB(_ data: Data) -> SyncedLyrics? {
        struct Response: Decodable { let syncedLyrics: String? }
        guard let response = try? JSONDecoder().decode(Response.self, from: data),
              let lrc = response.syncedLyrics else { return nil }
        return SyncedLyrics(lrc: lrc)
    }

    /// Reads the response of lrclib.net's search: the first result that has synced lyrics. Nil
    /// when no result has them.
    public static func firstFromLRCLIBSearch(_ data: Data) -> SyncedLyrics? {
        struct Result: Decodable { let syncedLyrics: String? }
        guard let results = try? JSONDecoder().decode([Result].self, from: data) else { return nil }
        return results.lazy.compactMap { $0.syncedLyrics.flatMap(SyncedLyrics.init(lrc:)) }.first
    }

    /// The words sung at `seconds`: the last line that has started. Nil before the first line
    /// and during an instrumental break (a line with no words).
    public func line(at seconds: Double) -> String? {
        guard let index = lines.lastIndex(where: { $0.time <= seconds }) else { return nil }
        let text = lines[index].text
        return text.isEmpty ? nil : text
    }

    private static func time(from tag: Substring) -> Double? {
        let parts = tag.split(separator: ":", maxSplits: 1)
        guard parts.count == 2, let minutes = Double(parts[0]), let seconds = Double(parts[1]) else {
            return nil
        }
        return minutes * 60 + seconds
    }
}
