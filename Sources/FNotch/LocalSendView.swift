import FNotchCore
import SwiftUI

/// The LocalSend section: the devices found nearby by name, and a drop area that sends files to
/// the one chosen. Takes the whole open Panel below the navbar.
struct LocalSendView: View {
    let service: LocalSendService
    /// Whether the Panel is open. The section stays chosen while it is closed, but the search
    /// runs only while it can be seen.
    let isOpen: Bool
    @Environment(\.panelScale) private var s
    @State private var chosenID: String?
    /// A reminder shown for a moment, such as picking a device before dropping.
    @State private var notice: String?

    /// The device files go to: the one chosen, or the only one there is.
    private var recipient: LocalSendPeer? {
        service.peers.first { $0.id == chosenID } ?? (service.peers.count == 1 ? service.peers.first : nil)
    }

    var body: some View {
        FileDropArea(prompt: prompt, status: service.transfer.message ?? notice, onFiles: send) {
            peerList
        }
        .onChange(of: isOpen, initial: true) { _, open in
            if open { service.start() } else { service.stop() }
        }
        .onDisappear(perform: service.stop)
        .task(id: notice) {
            guard notice != nil else { return }
            try? await Task.sleep(for: .seconds(2))
            notice = nil
        }
    }

    private var prompt: String {
        if let recipient { return "Drop files here to send them to \(recipient.alias)" }
        return service.peers.isEmpty ? "Open LocalSend on the other device" : "Pick a device to send to"
    }

    /// This Mac's name, an arrow, then the devices found. The name shows that files leave from here.
    private var peerList: some View {
        HStack(spacing: 6 * s) {
            Label(service.deviceName, systemImage: "laptopcomputer")
                .font(.system(size: 10 * s, weight: .semibold))
                .foregroundStyle(.white.opacity(0.9))
                .lineLimit(1)
                .frame(maxWidth: 110 * s)
                .fixedSize(horizontal: true, vertical: false)
            Image(systemName: "arrow.right")
                .font(.system(size: 9 * s, weight: .bold))
                .foregroundStyle(.white.opacity(0.5))
                .accessibilityHidden(true)
            if service.peers.isEmpty {
                Label("Looking for devices…", systemImage: "magnifyingglass")
                    .font(.system(size: 10 * s))
                    .foregroundStyle(.white.opacity(0.6))
                    .lineLimit(1)
            } else {
                ScrollView(.horizontal) {
                    HStack(spacing: 6 * s) {
                        ForEach(service.peers) { peer in chip(peer) }
                    }
                }
                .scrollIndicators(.hidden)
            }
        }
        .frame(height: 24 * s)
    }

    private func chip(_ peer: LocalSendPeer) -> some View {
        let selected = recipient == peer
        return Button { chosenID = peer.id } label: {
            Label(peer.alias, systemImage: Self.icon(for: peer))
                .font(.system(size: 10 * s, weight: .semibold))
                .foregroundStyle(.white.opacity(selected ? 1 : 0.7))
                .lineLimit(1)
                .padding(.horizontal, 8 * s)
                .padding(.vertical, 4 * s)
                .background(.white.opacity(selected ? 0.25 : 0.1), in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func send(_ urls: [URL]) {
        guard let recipient else {
            notice = "Pick a device first"
            return
        }
        service.send(urls, to: recipient)
        if urls.isEmpty { notice = "No files to send" }
    }

    private static func icon(for peer: LocalSendPeer) -> String {
        switch peer.deviceType {
        case "mobile": "iphone"
        case "desktop": "desktopcomputer"
        case "web": "globe"
        case "server", "headless": "server.rack"
        default: "laptopcomputer"
        }
    }
}
