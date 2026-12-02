import AppKit
import FNotchCore
import SwiftUI

@MainActor @Observable
final class PanelModel {
    var isOpen = false
    var notchSize = CGSize.zero
}

/// Owns the window around the Notch and decides when the Panel opens and closes.
///
/// The window always has the open size and never resizes; only the shape inside it
/// animates. While closed it ignores the mouse, so it never blocks clicks.
@MainActor
final class PanelController {
    private let model = PanelModel()
    private let window: NSPanel
    private var geometry: PanelGeometry?
    private var behavior = PanelBehavior()
    private var wake: Task<Void, Never>?
    private var monitors: [Any] = []

    init() {
        window = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                         backing: .buffered, defer: false)
        window.level = NSWindow.Level(rawValue: NSWindow.Level.mainMenu.rawValue + 3)
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        window.backgroundColor = .clear
        window.isOpaque = false
        window.hasShadow = false
        window.hidesOnDeactivate = false
        window.ignoresMouseEvents = true
        window.contentView = NSHostingView(rootView: PanelView(model: model))

        placeOnBuiltInScreen()
        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.placeOnBuiltInScreen() }
        }

        // Event-driven hover detection: nothing runs unless the pointer moves.
        let events: NSEvent.EventTypeMask = [.mouseMoved, .leftMouseDragged]
        let global = NSEvent.addGlobalMonitorForEvents(matching: events) { [weak self] _ in
            MainActor.assumeIsolated { self?.pointerMoved() }
        }
        let local = NSEvent.addLocalMonitorForEvents(matching: events) { [weak self] event in
            MainActor.assumeIsolated { self?.pointerMoved() }
            return event
        }
        monitors = [global, local].compactMap { $0 }
    }

    private func placeOnBuiltInScreen() {
        let builtIn = NSScreen.screens.first { screen in
            let key = NSDeviceDescriptionKey("NSScreenNumber")
            guard let id = screen.deviceDescription[key] as? CGDirectDisplayID else { return false }
            return CGDisplayIsBuiltin(id) != 0
        }
        guard let screen = builtIn else {
            geometry = nil
            behavior = PanelBehavior()
            apply()
            window.orderOut(nil)
            return
        }

        var notchSize = CGSize(width: 180, height: 32)
        if let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea {
            notchSize = CGSize(width: screen.frame.width - left.width - right.width,
                               height: screen.safeAreaInsets.top)
        }
        let geometry = PanelGeometry(screen: screen.frame, notchSize: notchSize)
        self.geometry = geometry
        model.notchSize = notchSize
        window.setFrame(geometry.open, display: true)
        window.orderFrontRegardless()
    }

    private var now: Double { ProcessInfo.processInfo.systemUptime }

    private func pointerMoved() {
        guard let geometry else { return }
        let hovering = geometry.isHovering(NSEvent.mouseLocation, isOpen: behavior.isOpen)
        behavior.pointer(overPanel: hovering, at: now)
        apply()
    }

    /// Shows the behavior's result and sleeps until its next change; no polling.
    private func apply() {
        setOpen(behavior.isOpen)
        wake?.cancel()
        wake = nil
        guard let due = behavior.nextChange else { return }
        wake = Task { [weak self] in
            try? await Task.sleep(for: .seconds(max(0, due - (self?.now ?? due))))
            guard !Task.isCancelled, let self else { return }
            self.behavior.time(passesTo: self.now)
            self.apply()
        }
    }

    private func setOpen(_ open: Bool) {
        window.ignoresMouseEvents = !open
        model.isOpen = open
    }
}
