import FNotchCore
import SwiftUI

/// The Clipboard notes column of the open Panel, wired to the model. The notes live in the
/// service; this view only draws them and forwards clicks.
struct ClipboardNotesView: View {
    let model: PanelModel

    var body: some View {
        ClipboardNotesColumn(notes: model.clipboardNotes.notes,
                             onPaste: model.saveClipboardNote,
                             onCopy: model.copyClipboardNote,
                             onRemove: model.removeClipboardNote)
    }
}

/// The column itself: a Paste button, then the saved notes in a scrolling list. A click on a
/// note copies it to the clipboard; the small cross removes it.
struct ClipboardNotesColumn: View {
    let notes: [String]
    /// Saves the clipboard's text; false when there was none.
    var onPaste: () -> Bool = { false }
    var onCopy: (String) -> Void = { _ in }
    var onRemove: (String) -> Void = { _ in }
    @Environment(\.panelScale) private var s
    /// What the last press did, shown in the header for a moment.
    @State private var status: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6 * s) {
            header
            if notes.isEmpty {
                emptyState
            } else {
                ScrollView(.vertical) {
                    VStack(spacing: 4 * s) {
                        ForEach(notes, id: \.self) { note in row(note) }
                    }
                }
                .scrollIndicators(.hidden)
            }
        }
        // Kept inside the Panel's 44-point bottom corner, like the other columns.
        .padding(.leading, 10 * s)
        .padding(.trailing, 14 * s)
        .padding(.top, 4 * s)
        .padding(.bottom, 14 * s)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .task(id: status) {
            guard status != nil else { return }
            try? await Task.sleep(for: .seconds(1.5))
            status = nil
        }
    }

    private var header: some View {
        HStack(spacing: 6 * s) {
            Button(action: paste) {
                Label("Paste", systemImage: "doc.on.clipboard")
                    .font(.system(size: 10 * s, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(.horizontal, 8 * s)
                    .padding(.vertical, 4 * s)
                    .background(.white.opacity(0.12), in: Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Paste clipboard as a note")
            .accessibilityHint("Saves the text on the clipboard")
            Spacer(minLength: 0)
            if let status {
                Text(status)
                    .font(.system(size: 9 * s))
                    .foregroundStyle(.white.opacity(0.6))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .accessibilityHidden(true)
            }
        }
        .frame(height: 22 * s)
    }

    private var emptyState: some View {
        Text("Copy some text, then press Paste to keep it here.")
            .font(.system(size: 10 * s))
            .foregroundStyle(.white.opacity(0.6))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// The copy button is the note's whole tile; the cross is its sibling, never nested, so a
    /// click on it does not also copy.
    private func row(_ note: String) -> some View {
        ZStack(alignment: .topTrailing) {
            Button {
                onCopy(note)
                status = "Copied"
            } label: {
                Text(note)
                    .font(.system(size: 10 * s))
                    .foregroundStyle(.white.opacity(0.9))
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, 7 * s)
                    .padding(.trailing, 20 * s)
                    .padding(.vertical, 5 * s)
                    .background(.white.opacity(0.07),
                                in: RoundedRectangle(cornerRadius: 8 * s, style: .continuous))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Note: \(note)")
            .accessibilityHint("Copies this note to the clipboard")

            Button { onRemove(note) } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 7 * s, weight: .bold))
                    .foregroundStyle(.white.opacity(0.6))
                    .frame(width: 16 * s, height: 16 * s)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.top, 3 * s)
            .padding(.trailing, 3 * s)
            .accessibilityLabel("Remove note")
        }
    }

    private func paste() {
        status = onPaste() ? "Saved" : "Nothing to save"
    }
}
