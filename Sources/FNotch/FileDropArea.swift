import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// A dashed area that takes files dropped on it, or picked with its button, and hands them to
/// `onFiles`. The AirDrop and LocalSend sections share it; each says what it sends to.
struct FileDropArea<Header: View>: View {
    let prompt: String
    /// One line under the button, such as what the last send did. Nil leaves the space empty.
    var status: String?
    var onFiles: ([URL]) -> Void
    @ViewBuilder var header: Header
    @Environment(\.panelScale) private var s
    @State private var isTargeted = false

    var body: some View {
        VStack(spacing: 8 * s) {
            header
            Text(prompt)
                .font(.system(size: 11 * s, weight: .semibold))
                .foregroundStyle(.white.opacity(0.9))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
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
        .padding(.horizontal, 8 * s)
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
    }

    /// Reads the file links on the drop, then hands them over. Only files are taken.
    private func receive(_ providers: [NSItemProvider]) -> Bool {
        let files = providers.filter { $0.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) }
        guard !files.isEmpty else { return false }
        Task { @MainActor in
            var urls: [URL] = []
            for provider in files {
                if let url = await Self.fileURL(from: provider) { urls.append(url) }
            }
            onFiles(urls)
        }
        return true
    }

    private func chooseFiles() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = true
        guard panel.runModal() == .OK else { return }
        onFiles(panel.urls)
    }

    private static func fileURL(from provider: NSItemProvider) async -> URL? {
        await withCheckedContinuation { continuation in
            _ = provider.loadObject(ofClass: URL.self) { url, _ in
                continuation.resume(returning: url)
            }
        }
    }
}
