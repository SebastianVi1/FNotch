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
            new.styleMask = [.titled, .closable, .resizable]
            new.setContentSize(SettingsView.minimumSize)
            new.contentMinSize = SettingsView.minimumSize
            new.isReleasedWhenClosed = false
            new.center()
            window = new
        }
        LaunchAtLogin.shared.refresh()
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }
}

/// The LocalSend alias as text. It is saved when the user presses Return, so a half-typed
/// name is never sent; the button makes up a new one.
private struct LocalSendNameField: View {
    @Bindable private var settings = AppSettings.shared
    @State private var draft = AppSettings.shared.localSendAlias

    var body: some View {
        HStack {
            TextField("Name", text: $draft)
                .onSubmit(commit)
            Button("New name") {
                settings.rollLocalSendAlias()
                draft = settings.localSendAlias
            }
        }
        .onDisappear(perform: commit)
    }

    private func commit() {
        settings.localSendAlias = draft
        draft = settings.localSendAlias
    }
}

struct SettingsView: View {
    static let minimumSize = CGSize(width: 620, height: 520)

    @Bindable private var settings = AppSettings.shared
    @Bindable private var launchAtLogin = LaunchAtLogin.shared

    var body: some View {
        Form {
            Section {
                HStack(spacing: 8) {
                    ForEach(SettingsPreset.allCases, id: \.self) { preset in
                        Button(preset.title) { settings.apply(preset) }
                            .frame(maxWidth: .infinity)
                    }
                }
            } header: {
                Text("Presets")
            } footer: {
                Text("A preset sets the look, the Widgets and the subtitle. It keeps the music player and the full-screen choice.")
            }

            Section("Appearance") {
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
            }

            Section("Panel size") {
                HStack(spacing: 10) {
                    ForEach(PanelSize.allCases, id: \.self) { size in
                        sizeCard(size)
                    }
                }
            }

            Section("Music") {
                Toggle("Music player", isOn: $settings.musicPlayer)
                Toggle("Hide the notch while a video is full screen", isOn: $settings.hidesInFullScreen)
                Picker("Song subtitle", selection: $settings.subtitle) {
                    ForEach(SubtitlePlacement.allCases, id: \.self) { placement in
                        Text(placement.title).tag(placement)
                    }
                }
            }

            Section {
                widgetBar
            } header: {
                Text("Widgets")
            } footer: {
                Text("The bar shows the Panel from left to right. Use the arrows to move a widget.")
            }

            Section {
                LocalSendNameField()
            } header: {
                Text("LocalSend")
            } footer: {
                Text("The name the other devices show when you send them files.")
            }

            Section("General") {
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
        }
        .formStyle(.grouped)
        .onAppear { launchAtLogin.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            launchAtLogin.refresh()
        }
        .frame(minWidth: Self.minimumSize.width, minHeight: Self.minimumSize.height)
    }

    /// The Panel's columns as one row, left to right in the order it draws them: the player
    /// first (it cannot move), then each Widget with its switch and arrows.
    private var widgetBar: some View {
        HStack(alignment: .top, spacing: 8) {
            playerChip
            ForEach(settings.widgetOrder, id: \.self) { widget in
                widgetChip(widget)
            }
        }
        .padding(.vertical, 4)
    }

    private var playerChip: some View {
        VStack(spacing: 8) {
            Text("Player")
                .font(.callout.weight(.semibold))
            Text("Always first")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 88)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    /// One Widget: its name, its switch, then arrows that move its column left or right.
    private func widgetChip(_ widget: Widget) -> some View {
        let order = settings.widgetOrder
        let index = order.firstIndex(of: widget) ?? 0
        return VStack(spacing: 8) {
            Text(widget.title)
                .font(.callout.weight(.semibold))
                .multilineTextAlignment(.center)
                .lineLimit(2)
            Toggle("Show \(widget.title)", isOn: isOn(widget))
                .toggleStyle(.switch)
                .labelsHidden()
            HStack(spacing: 14) {
                Button {
                    settings.widgetOrder = Widget.moving(widget, by: -1, in: order)
                } label: {
                    Image(systemName: "chevron.left")
                }
                .disabled(index == 0)
                .accessibilityLabel("Move \(widget.title) left")
                Button {
                    settings.widgetOrder = Widget.moving(widget, by: 1, in: order)
                } label: {
                    Image(systemName: "chevron.right")
                }
                .disabled(index == order.count - 1)
                .accessibilityLabel("Move \(widget.title) right")
            }
            .buttonStyle(.borderless)
        }
        .frame(maxWidth: .infinity, minHeight: 88)
        .padding(.vertical, 4)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    /// The on/off setting of one Widget.
    private func isOn(_ widget: Widget) -> Binding<Bool> {
        switch widget {
        case .mirror: $settings.mirror
        case .calendar: $settings.calendar
        case .pomodoro: $settings.pomodoro
        case .clipboardNotes: $settings.clipboardNotes
        }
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
