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
        }
        .padding(20)
        .frame(width: 320)
    }
}
