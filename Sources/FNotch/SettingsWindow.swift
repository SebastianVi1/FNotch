import AppKit
import FNotchCore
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
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }
}

struct SettingsView: View {
    @Bindable private var settings = AppSettings.shared

    var body: some View {
        Form {
            Picker("Style", selection: $settings.style) {
                Text("Solid").tag(Style.solid)
                Text("Translucent").tag(Style.translucent)
            }
            .pickerStyle(.segmented)
            Picker("Idle view", selection: $settings.idle) {
                Text("Clock and wave").tag(IdleChoice.clockAndWave)
                Text("Clock only").tag(IdleChoice.clockOnly)
                Text("Wave only").tag(IdleChoice.waveOnly)
            }
        }
        .padding(20)
        .frame(width: 320)
    }
}
