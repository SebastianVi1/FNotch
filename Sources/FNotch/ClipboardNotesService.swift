import AppKit
import FNotchCore

/// The saved clipboard notes. Does nothing until the user presses Paste or copies a note, so it
/// never reads the clipboard on its own. Every change is saved at once.
@MainActor @Observable
final class ClipboardNotesService {
    private var store = ClipboardNotes(loadingFrom: .standard) {
        didSet { store.save(to: .standard) }
    }

    /// The saved notes, newest first.
    var notes: [String] { store.notes }

    /// Saves the clipboard's text as the newest note. False when the clipboard holds no text.
    func saveFromClipboard() -> Bool {
        guard let text = NSPasteboard.general.string(forType: .string) else { return false }
        return store.add(text)
    }

    /// Puts a note on the clipboard, replacing what was there.
    func copy(_ note: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(note, forType: .string)
    }

    func remove(_ note: String) {
        store.remove(note)
    }
}
