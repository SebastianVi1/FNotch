import AppKit
import FNotchCore
import SwiftUI
import UniformTypeIdentifiers

/// The AirDrop section: a drop area that sends the files dropped on it, and a button that does
/// the same for files picked in a dialog. Takes the whole open Panel below the navbar.
struct AirDropView: View {
    /// Sends the files; false when AirDrop could not start.
    var send: ([URL]) -> Bool
    @Environment(\.panelScale) private var s
    @State private var isTargeted = false
    /// What the last send did, shown for a moment.
    @State private var status: String?

    var body: some View {
        VStack(spacing: 8 * s) {
            Image(systemName: "dot.radiowaves.left.and.right")
                .font(.system(size: 26 * s))
                .foregroundStyle(.white.opacity(isTargeted ? 1 : 0.7))
                .accessibilityHidden(true)
            Text("Drop files here to send them with AirDrop")
                .font(.system(size: 11 * s, weight: .semibold))
                .foregroundStyle(.white.opacity(0.9))
            Button(action: chooseFiles) {
                Text("Choose Files…")
                    .font(.system(size: 10 * s, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(.horizontal, 10 * s)
                    .padding(.vertical, 4 * s)
                    .background(.white.opacity(0.12), in: Capsule())
            }
            .buttonStyle(.plain)
            Text(status ?? " ")
                .font(.system(size: 9 * s))
                .foregroundStyle(.white.opacity(0.6))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(height: 11 * s)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                .fill(.white.opacity(isTargeted ? 0.12 : 0.06))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                .strokeBorder(.white.opacity(isTargeted ? 0.6 : 0.25),
                              style: StrokeStyle(lineWidth: 1, dash: [4 * s, 3 * s]))
        )
        // Clears the Panel's 44-point bottom corner, like the other columns.
        .padding(.horizontal, 26 * s)
        .padding(.top, 4 * s)
        .padding(.bottom, 14 * s)
        .onDrop(of: [.fileURL], isTargeted: $isTargeted, perform: receive)
        .task(id: status) {
            guard status != nil else { return }
            try? await Task.sleep(for: .seconds(2))
            status = nil
        }
    }

    /// Reads the file links on the drop, then sends them. Only files are taken.
    private func receive(_ providers: [NSItemProvider]) -> Bool {
        let files = providers.filter { $0.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) }
        guard !files.isEmpty else { return false }
        Task { @MainActor in
            var urls: [URL] = []
            for provider in files {
                if let url = await Self.fileURL(from: provider) { urls.append(url) }
            }
            report(send(urls), count: urls.count)
        }
        return true
    }

    private func chooseFiles() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = true
        guard panel.runModal() == .OK else { return }
        report(send(panel.urls), count: panel.urls.count)
    }

    private func report(_ sent: Bool, count: Int) {
        status = sent ? "Choose a device in the AirDrop window" : (count == 0 ? "No files to send" : "AirDrop could not start")
    }

    private static func fileURL(from provider: NSItemProvider) async -> URL? {
        await withCheckedContinuation { continuation in
            _ = provider.loadObject(ofClass: URL.self) { url, _ in
                continuation.resume(returning: url)
            }
        }
    }
}
