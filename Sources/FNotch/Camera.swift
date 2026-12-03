import AVFoundation
import Synchronization

/// The session is only ever touched on the camera's serial queue.
private struct SessionBox: @unchecked Sendable {
    let session: AVCaptureSession
    init(_ session: AVCaptureSession) { self.session = session }
}

private final class Latest: Sendable {
    let value = Mutex(0)
}

/// The live camera behind the Mirror. Creating one touches nothing: the camera is opened
/// and permission asked for only by `start()`, and `stop()` always wins over a start that
/// has not finished. Video only; there is no audio and no output, so nothing is recorded.
@MainActor @Observable
final class Camera {
    enum State: Equatable {
        case off
        /// Waiting for the answer to the permission question, or for the camera to open.
        case starting
        case running
        /// The user refused access.
        case denied
        /// No camera, or it failed to open or stopped running.
        case unavailable
    }

    private(set) var state = State.off

    @ObservationIgnored let session = AVCaptureSession()
    /// Every change to the session happens on this one queue; `startRunning()` blocks.
    @ObservationIgnored private let queue = DispatchQueue(label: "FNotch.camera", qos: .userInitiated)
    /// Raised by every start and stop. A start only goes on while its number is still the
    /// latest; the queue reads it through the Mutex, the main actor through `generation`.
    @ObservationIgnored private let latest = Latest()
    @ObservationIgnored private var generation = 0
    @ObservationIgnored private var deviceID: String?
    @ObservationIgnored private var observers: [any NSObjectProtocol] = []

    /// Opens the camera, asking permission first if the user was never asked.
    func start() {
        guard state != .starting, state != .running else { return }
        let mine = nextGeneration()
        state = .starting
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            open(mine)
        case .notDetermined:
            Task {
                let granted = await AVCaptureDevice.requestAccess(for: .video)
                guard mine == generation else { return }
                if granted { open(mine) } else { state = .denied }
            }
        case .restricted:
            state = .unavailable
        default:
            state = .denied
        }
    }

    /// Turns the camera off at once, whatever stage a start has reached.
    func stop() {
        _ = nextGeneration()
        state = .off
        let box = SessionBox(session)
        queue.async { Self.close(box.session) }
    }

    private func nextGeneration() -> Int {
        generation += 1
        latest.value.withLock { $0 = generation }
        return generation
    }

    private func open(_ mine: Int) {
        watchForFailure()
        let box = SessionBox(session)
        let latest = latest
        queue.async { [weak self] in
            let session = box.session
            guard latest.value.withLock({ $0 }) == mine else { return }
            let id = Self.configure(session)
            if id != nil {
                session.startRunning()
            }
            // A stop that arrived while `startRunning()` blocked is still queued behind us.
            let running = id != nil && session.isRunning && latest.value.withLock({ $0 }) == mine
            if !running { Self.close(session) }
            DispatchQueue.main.async {
                MainActor.assumeIsolated { self?.opened(mine, deviceID: running ? id : nil) }
            }
        }
    }

    private func opened(_ mine: Int, deviceID id: String?) {
        guard mine == generation else { return }
        deviceID = id
        state = id == nil ? .unavailable : .running
    }

    /// Puts the default camera in the session; returns its ID, or nil if that is not possible.
    private nonisolated static func configure(_ session: AVCaptureSession) -> String? {
        guard let device = AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: device) else { return nil }
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        session.inputs.forEach(session.removeInput)
        guard session.canAddInput(input) else { return nil }
        session.addInput(input)
        return device.uniqueID
    }

    private nonisolated static func close(_ session: AVCaptureSession) {
        if session.isRunning { session.stopRunning() }
        session.beginConfiguration()
        session.inputs.forEach(session.removeInput)
        session.commitConfiguration()
    }

    /// A runtime error, or the camera being unplugged, ends a running session.
    private func watchForFailure() {
        guard observers.isEmpty else { return }
        let center = NotificationCenter.default
        observers = [
            center.addObserver(forName: AVCaptureSession.runtimeErrorNotification,
                               object: session, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.failed() }
            },
            center.addObserver(forName: AVCaptureDevice.wasDisconnectedNotification,
                               object: nil, queue: .main) { [weak self] note in
                let id = (note.object as? AVCaptureDevice)?.uniqueID
                MainActor.assumeIsolated {
                    if let self, id == self.deviceID { self.failed() }
                }
            },
        ]
    }

    private func failed() {
        guard state == .running else { return }
        stop()
        state = .unavailable
    }
}
