import Foundation

/// The text the Clipboard notes widget keeps: pieces the user chose to save from the clipboard,
/// newest first. Pure: the caller reads the clipboard and saves the result.
public struct ClipboardNotes: Equatable, Sendable {
    /// Most notes kept; saving one more drops the oldest.
    public static let limit = 20
    /// Longest note kept; anything beyond is cut off when saved.
    public static let maxLength = 2_000

    public private(set) var notes: [String] = []

    private static let key = "clipboardNoteItems"

    public init() {}

    /// Reads saved notes; anything missing or unreadable means no notes.
    public init(loadingFrom defaults: UserDefaults) {
        guard let data = defaults.data(forKey: Self.key),
              let saved = try? JSONDecoder().decode([String].self, from: data) else { return }
        notes = Array(saved.prefix(Self.limit))
    }

    public func save(to defaults: UserDefaults) {
        guard let data = try? JSONEncoder().encode(notes) else { return }
        defaults.set(data, forKey: Self.key)
    }

    /// Saves text as the newest note. Surrounding whitespace is trimmed. Blank text is ignored
    /// (false); text already saved moves to the top instead of repeating.
    @discardableResult
    public mutating func add(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        let kept = String(trimmed.prefix(Self.maxLength))
        notes.removeAll { $0 == kept }
        notes.insert(kept, at: 0)
        if notes.count > Self.limit { notes.removeLast(notes.count - Self.limit) }
        return true
    }

    /// Deletes one note. Other notes keep their order.
    public mutating func remove(_ note: String) {
        notes.removeAll { $0 == note }
    }
}
