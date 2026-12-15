import SwiftUI

/// The AirDrop section: a drop area that sends the files dropped on it, and a button that does
/// the same for files picked in a dialog. Takes the whole open Panel below the navbar.
struct AirDropView: View {
    /// Sends the files; false when AirDrop could not start.
    var send: ([URL]) -> Bool
    @Environment(\.panelScale) private var s
    /// What the last send did, shown for a moment.
    @State private var status: String?

    var body: some View {
        FileDropArea(prompt: "Drop files here to send them with AirDrop", status: status, onFiles: sendFiles) {
            Image(systemName: "dot.radiowaves.left.and.right")
                .font(.system(size: 26 * s))
                .foregroundStyle(.white.opacity(0.7))
                .accessibilityHidden(true)
        }
        .task(id: status) {
            guard status != nil else { return }
            try? await Task.sleep(for: .seconds(2))
            status = nil
        }
    }

    private func sendFiles(_ urls: [URL]) {
        let sent = send(urls)
        status = sent ? "Choose a device in the AirDrop window" : (urls.isEmpty ? "No files to send" : "AirDrop could not start")
    }
}
