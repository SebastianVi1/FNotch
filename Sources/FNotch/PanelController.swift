import AppKit
import FNotchCore
import SwiftUI

@MainActor @Observable
final class PanelModel {
    var isOpen = false
    var notchSize = CGSize.zero
    var content = PanelContent.idle
    /// The decoded album art for `content`; nil when there is none or it cannot be read.
    var artwork: NSImage?
    /// Art and equalizer beside the closed Notch; decided by PanelBehavior.
    var showsBesideNotch = false
    /// Whether sound is playing right now; the equalizer is still when it is not.
    var isPlaying = false
    var showsClock = true
    var showsWave = true
    /// True only while the Panel is open and the track plays; the progress bar moves then.
    var animatesProgress = false
    var send: (PlaybackCommand) -> Void = { _ in }
}

/// The Panel is non-activating, so its first click must be accepted explicitly; this lets
/// the gear work at once without FNotch taking focus from the other app.
private final class FirstClickHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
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
    private var scheduledDue: Double?
    private var monitors: [Any] = []
    private var nowPlayingMonitor: NowPlayingMonitor?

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
        window.contentView = FirstClickHostingView(rootView: PanelView(model: model))

        model.send = { PlaybackCommander.send($0) }
        placeOnBuiltInScreen()
        observeIdleChoice()
        observeMusicPlayer()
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

        let nowPlayingMonitor = NowPlayingMonitor { [weak self] in self?.playbackChanged($0) }
        self.nowPlayingMonitor = nowPlayingMonitor
        if behavior.musicPlayerOn { nowPlayingMonitor.startFresh() }
    }

    /// Follows the music player switch: off stops the adapter, on starts it afresh.
    private func observeMusicPlayer() {
        let on = withObservationTracking {
            AppSettings.shared.musicPlayer
        } onChange: { [weak self] in
            Task { @MainActor in self?.observeMusicPlayer() }
        }
        guard on != behavior.musicPlayerOn else { return }
        behavior.musicPlayerOn = on
        if on {
            nowPlayingMonitor?.startFresh()
        } else {
            nowPlayingMonitor?.stopWithoutWaiting()
        }
        model.content = behavior.content
        model.animatesProgress = behavior.animatesProgress
        model.isPlaying = false
        model.artwork = nil
        apply()
    }

    private func playbackChanged(_ nowPlaying: NowPlaying?) {
        let oldArtwork = behavior.nowPlaying?.artwork
        behavior.playback(nowPlaying, at: now)
        model.content = behavior.content
        model.animatesProgress = behavior.animatesProgress
        model.isPlaying = nowPlaying?.isPlaying == true
        if nowPlaying?.artwork != oldArtwork {
            model.artwork = nowPlaying?.artwork.flatMap { NSImage(data: $0) }
        }
        // PanelController only wakes when nextChange changes; the 3 s after pausing start here.
        apply()
    }

    /// Hands the saved Idle view choice to the behavior now and after every change.
    private func observeIdleChoice() {
        let idle = withObservationTracking {
            AppSettings.shared.idle
        } onChange: { [weak self] in
            Task { @MainActor in self?.observeIdleChoice() }
        }
        behavior.idle = idle
        model.showsClock = behavior.showsClock
        model.showsWave = behavior.showsWave
    }

    private func placeOnBuiltInScreen() {
        let builtIn = NSScreen.screens.first { screen in
            let key = NSDeviceDescriptionKey("NSScreenNumber")
            guard let id = screen.deviceDescription[key] as? CGDirectDisplayID else { return false }
            return CGDisplayIsBuiltin(id) != 0
        }
        guard let screen = builtIn else {
            geometry = nil
            reset()
            window.orderOut(nil)
            return
        }

        var notchSize = CGSize(width: 180, height: 32)
        if let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea {
            notchSize = CGSize(width: screen.frame.width - left.width - right.width,
                               height: screen.safeAreaInsets.top)
        }
        let new = PanelGeometry(screen: screen.frame, notchSize: notchSize)
        // Screen notifications arrive for many reasons; leave an unchanged Panel alone.
        if new == geometry && window.isVisible { return }

        geometry = new
        reset()
        model.notchSize = notchSize
        window.setFrame(new.open, display: true)
        window.orderFrontRegardless()
        // The pointer may be resting on the new Notch without moving.
        evaluatePointer()
    }

    /// Closes the Panel and forgets any pending change.
    private func reset() {
        behavior.reset()
        apply()
    }

    private var now: Double { ProcessInfo.processInfo.systemUptime }

    private func evaluatePointer() {
        guard let geometry else { return }
        let hovering = geometry.isHovering(NSEvent.mouseLocation, isOpen: behavior.isOpen)
        behavior.pointer(overPanel: hovering, at: now)
        apply()
    }

    private func pointerMoved() { evaluatePointer() }

    /// Shows the behavior's result and sleeps until its next change; no polling.
    /// Does nothing when neither the result nor the next change differs from last time,
    /// so a stream of mouse moves costs only a rectangle test.
    private func apply() {
        setOpen(behavior.isOpen)
        if model.showsBesideNotch != behavior.showsBesideNotch {
            model.showsBesideNotch = behavior.showsBesideNotch
        }
        let due = behavior.nextChange
        guard due != scheduledDue else { return }
        wake?.cancel()
        wake = nil
        scheduledDue = due
        guard let due else { return }
        wake = Task { [weak self] in
            try? await Task.sleep(for: .seconds(max(0, due - (self?.now ?? due))))
            guard !Task.isCancelled, let self else { return }
            self.scheduledDue = nil
            self.behavior.time(passesTo: self.now)
            // Re-check the pointer: it may be resting still after the Panel opened or closed.
            self.evaluatePointer()
        }
    }

    private func setOpen(_ open: Bool) {
        if window.ignoresMouseEvents == open { window.ignoresMouseEvents = !open }
        if model.isOpen != open { model.isOpen = open }
        if model.animatesProgress != behavior.animatesProgress { model.animatesProgress = behavior.animatesProgress }
    }
}
