import AppKit
import FNotchCore
import ServiceManagement
import SwiftUI

/// Owns the Settings window. It is created the first time it is opened, not before.
@MainActor
final class SettingsWindow {
    static let shared = SettingsWindow()
    private var window: NSWindow?

    func show() {
        if window == nil {
            let new = NSWindow(contentViewController: NSHostingController(rootView: SettingsView()))
            new.title = "FNotch Settings"
            new.styleMask = [.titled, .closable]
            new.isReleasedWhenClosed = false
            new.center()
            window = new
        }
        LaunchAtLogin.shared.refresh()
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }
}

struct SettingsView: View {
    @Bindable private var settings = AppSettings.shared
    @Bindable private var launchAtLogin = LaunchAtLogin.shared

    var body: some View {
        Form {
            Picker("Style", selection: $settings.style) {
                Text("Solid").tag(Style.solid)
                Text("Translucent").tag(Style.translucent)
                Text("Black and white").tag(Style.blackAndWhite)
            }
            .pickerStyle(.segmented)
            Picker("Idle view", selection: $settings.idle) {
                Text("Clock and wave").tag(IdleChoice.clockAndWave)
                Text("Clock only").tag(IdleChoice.clockOnly)
                Text("Wave only").tag(IdleChoice.waveOnly)
            }

            HStack(spacing: 10) {
                ForEach(PanelSize.allCases, id: \.self) { size in
                    sizeCard(size)
                }
            }

            Toggle("Music player", isOn: $settings.musicPlayer)

            Toggle("Launch at login", isOn: Binding(
                get: { launchAtLogin.isOn },
                set: { launchAtLogin.setOn($0) }
            ))
            if launchAtLogin.needsApproval {
                Text("Approve FNotch in System Settings to launch it at login.")
                    .font(.caption)
                Button("Open Login Items…") { SMAppService.openSystemSettingsLoginItems() }
            }
            if let message = launchAtLogin.errorMessage {
                Text(message).font(.caption).foregroundStyle(.red)
            }
        }
        .onAppear { launchAtLogin.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            launchAtLogin.refresh()
        }
        .padding(20)
        .frame(width: 400)
    }

    private func sizeCard(_ size: PanelSize) -> some View {
        let chosen = settings.panelSize == size
        return Button { settings.panelSize = size } label: {
            VStack(spacing: 2) {
                Text(size.name).font(.headline)
                Text("\(Int(size.size.width)) × \(Int(size.size.height))")
                    .font(.caption).monospacedDigit().foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 10)
            .background(chosen ? Color.accentColor.opacity(0.18) : Color.primary.opacity(0.05),
                        in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(chosen ? Color.accentColor : .clear, lineWidth: 2)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(size.name), \(Int(size.size.width)) by \(Int(size.size.height))")
        .accessibilityAddTraits(chosen ? .isSelected : [])
    }
}

private extension PanelSize {
    var name: String {
        switch self {
        case .small: "Small"
        case .medium: "Medium"
        }
    }
}
