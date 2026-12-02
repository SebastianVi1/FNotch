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

            sizeSlider("X (width)", $settings.panelSize.width, in: PanelGeometry.widthRange)
            sizeSlider("Y (height)", $settings.panelSize.height, in: PanelGeometry.heightRange)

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

    /// A bar that resizes the Panel; the Panel stays open while it is dragged.
    private func sizeSlider(_ title: String, _ value: Binding<CGFloat>,
                            in range: ClosedRange<CGFloat>) -> some View {
        LabeledContent(title) {
            HStack {
                Slider(value: value, in: range) { settings.isResizingPanel = $0 }
                    .accessibilityLabel(title)
                Text("\(Int(value.wrappedValue.rounded()))").monospacedDigit().frame(width: 36, alignment: .trailing)
            }
        }
    }
}
