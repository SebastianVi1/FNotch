import AppKit
import FNotchCore

/// Runs the mediaremote-adapter in a child process (never inside this app) and reports what
/// it streams. Event driven: the thread sleeps in a blocking read until the adapter prints.
///
/// Any failure (missing files, failed launch, crash, garbage output) reads as nothing playing.
/// A failing adapter is restarted only a couple of times, with growing pauses.
@MainActor
final class NowPlayingMonitor {
    private let onChange: (NowPlaying?) -> Void
    private var policy = AdapterRestartPolicy()
    private var child: Process?
    private var generation = 0
    private var restart: Task<Void, Never>?
    private var current: NowPlaying?
    private var terminationObserver: Any?
    private var signals: [DispatchSourceSignal] = []

    init(onChange: @escaping (NowPlaying?) -> Void) {
        self.onChange = onChange
        // The child must never outlive the app.
        terminationObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.stop() }
        }
        // A plain `kill` would end the app without running the notification above.
        for number in [SIGTERM, SIGINT] {
            signal(number, SIG_IGN)
            let source = DispatchSource.makeSignalSource(signal: number, queue: .main)
            source.setEventHandler { NSApp.terminate(nil) }
            source.resume()
            signals.append(source)
        }
    }

    /// Starts the adapter as if for the first time: earlier failures are forgotten.
    func startFresh() {
        policy = AdapterRestartPolicy()
        start()
    }

    /// Forgets the running child and everything scheduled for it, and returns the child.
    private func detachChild() -> Process? {
        restart?.cancel()
        restart = nil
        generation += 1
        let process = child
        child = nil
        return process
    }

    /// Stops the adapter without waiting: asks it to end, and kills it from a background
    /// queue if it is still running a second later. Never blocks the main thread.
    func stopWithoutWaiting() {
        if let process = detachChild(), process.isRunning {
            process.terminate()
            DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 1) {
                if process.isRunning { kill(process.processIdentifier, SIGKILL) }
            }
        }
        publish(nil)
    }

    func start() {
        guard child == nil else { return }
        restart?.cancel()
        restart = nil
        guard let (script, framework) = Self.adapterPaths() else {
            publish(nil)
            return
        }
        Self.terminateOrphans(matching: script.path)

        let process = AdapterProcess.perl(
            arguments: [script.path, framework.path, "stream", "--micros", "--debounce=100"],
            qualityOfService: .utility)
        let output = Pipe()
        process.standardOutput = output
        do {
            try process.run()
        } catch {
            publish(nil)
            scheduleRestart(afterRunning: 0)
            return
        }
        child = process
        generation += 1
        let runGeneration = generation
        let startedAt = ProcessInfo.processInfo.systemUptime
        let reader = output.fileHandleForReading

        Thread.detachNewThread { [weak self] in
            var stream = NowPlayingStream()
            var last: NowPlaying?
            while true {
                let chunk = reader.availableData
                if chunk.isEmpty { break }
                stream.feed(chunk)
                if stream.nowPlaying != last {
                    last = stream.nowPlaying
                    let value = last
                    Task { @MainActor in self?.received(value, from: runGeneration) }
                }
            }
            process.waitUntilExit()
            let ran = ProcessInfo.processInfo.systemUptime - startedAt
            Task { @MainActor in self?.exited(generation: runGeneration, afterRunning: ran) }
        }
    }

    /// Stops the adapter and waits briefly for it to exit; kills it if it does not.
    func stop() {
        if let process = detachChild(), process.isRunning {
            process.terminate()
            let deadline = Date().addingTimeInterval(1)
            while process.isRunning && Date() < deadline { usleep(10_000) }
            if process.isRunning { kill(process.processIdentifier, SIGKILL) }
        }
        publish(nil)
    }

    private func received(_ value: NowPlaying?, from runGeneration: Int) {
        guard runGeneration == generation else { return }
        publish(value)
    }

    private func exited(generation exitedGeneration: Int, afterRunning seconds: Double) {
        guard exitedGeneration == generation else { return }
        child = nil
        publish(nil)
        scheduleRestart(afterRunning: seconds)
    }

    private func scheduleRestart(afterRunning seconds: Double) {
        guard let delay = policy.adapterExited(afterRunning: seconds) else { return }
        restart = Task { [weak self] in
            try? await Task.sleep(for: .seconds(delay))
            guard !Task.isCancelled else { return }
            self?.start()
        }
    }

    private func publish(_ value: NowPlaying?) {
        guard value != current else { return }
        current = value
        onChange(value)
    }

    static func adapterPaths() -> (script: URL, framework: URL)? {
        let bundle = Bundle.main
        guard let script = bundle.url(forResource: "mediaremote-adapter", withExtension: "pl"),
              let framework = bundle.privateFrameworksURL?
                .appendingPathComponent("MediaRemoteAdapter.framework"),
              FileManager.default.fileExists(atPath: framework.path) else { return nil }
        return (script, framework)
    }

    /// An app that was killed outright cannot stop its child. Adapters left behind by such an
    /// app (parent is launchd) and running our script are ended before starting a new one.
    /// Runs off the main thread. Only processes whose parent is already launchd are ended,
    /// so a child started meanwhile (by a restart or a stop/start toggle) is never touched.
    private nonisolated static func terminateOrphans(matching scriptPath: String) {
        DispatchQueue.global(qos: .utility).async {
            let list = Process()
            list.executableURL = URL(fileURLWithPath: "/bin/ps")
            list.arguments = ["-axo", "pid=,ppid=,command="]
            let pipe = Pipe()
            list.standardOutput = pipe
            list.standardError = FileHandle.nullDevice
            guard (try? list.run()) != nil else { return }
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            list.waitUntilExit()
            let output = String(decoding: data, as: UTF8.self)
            for pid in AdapterOrphans.pids(inProcessList: output, runningScript: scriptPath) {
                kill(pid, SIGTERM)
            }
        }
    }
}
