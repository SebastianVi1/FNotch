import CryptoKit
import FNotchCore
import Foundation
import OSLog
import UniformTypeIdentifiers

/// Finds the devices near the user that run LocalSend, and sends them files. Sending only: the
/// app does not receive. Searches while the LocalSend section is shown and not otherwise.
@MainActor
@Observable
final class LocalSendService {
    private(set) var peers: [LocalSendPeer] = []
    private(set) var transfer = LocalSendTransfer.idle
    /// The alias other devices see this app by, chosen in Settings.
    var deviceName: String { AppSettings.shared.localSendAlias }

    /// How long the result of a send stays in the section.
    private static let resultDuration = Duration.seconds(4)
    /// Long enough for the person at the other device to read the request and accept it.
    private static let acceptTimeout = 120.0
    fileprivate nonisolated static let log = Logger(subsystem: "io.github.sebastianvi1.FNotch", category: "LocalSend")

    private let fingerprint = UUID().uuidString
    private var device: LocalSendDevice { LocalSendDevice(alias: deviceName, fingerprint: fingerprint) }
    private var found: LocalSendPeers
    private var listener: (any DispatchSourceRead)?
    private var sending: Task<Void, Never>?
    private var clearing: Task<Void, Never>?

    init() {
        found = LocalSendPeers(ownFingerprint: fingerprint)
    }

    // MARK: Finding devices

    /// Joins the devices' multicast group and asks them to introduce themselves. Starting again
    /// forgets the devices found, so a device that went away leaves the list.
    func start() {
        stop()
        found.clear()
        peers = []
        guard let socket = MulticastSocket() else {
            Self.log.error("Could not join the LocalSend multicast group")
            return
        }
        let reader = DispatchSource.makeReadSource(fileDescriptor: socket.descriptor, queue: .main)
        reader.setEventHandler { [weak self] in
            guard let (data, address) = socket.receive() else { return }
            Task { @MainActor in self?.receive(data, from: address) }
        }
        reader.setCancelHandler { socket.close() }
        reader.resume()
        listener = reader
        socket.send(device.announcement())
    }

    func stop() {
        listener?.cancel()
        listener = nil
    }

    private func receive(_ announcement: Data, from address: String) {
        guard let peer = LocalSendPeer(announcement: announcement, from: address) else { return }
        found.found(peer)
        peers = found.all
    }

    // MARK: Sending

    /// Sends the files to the device. Ignored while another send is going or there is no file.
    func send(_ urls: [URL], to peer: LocalSendPeer) {
        let files = urls.compactMap(Self.file(at:))
        guard !transfer.isSending, !files.isEmpty else { return }
        let names = files.map(\.file.fileName)
        clearing?.cancel()
        transfer = .sending(files: names, to: peer.alias)
        sending = Task {
            do {
                try await upload(files, to: peer)
                transfer = .sent(files: names, to: peer.alias)
            } catch {
                Self.log.error("Send to \(peer.alias) failed: \(error.localizedDescription)")
                transfer = .failed((error as? LocalSendFailure) ?? .other, to: peer.alias)
            }
            clearing = Task {
                try? await Task.sleep(for: Self.resultDuration)
                guard !Task.isCancelled else { return }
                transfer = .idle
            }
        }
    }

    private typealias Item = (file: LocalSendFile, url: URL)

    /// Describes a regular file; nil for folders and anything unreadable.
    private static func file(at url: URL) -> Item? {
        guard let values = try? url.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey]),
              values.isRegularFile == true else { return nil }
        let type = UTType(filenameExtension: url.pathExtension)?.preferredMIMEType ?? "application/octet-stream"
        let file = LocalSendFile(id: UUID().uuidString, fileName: url.lastPathComponent,
                                 size: values.fileSize ?? 0, fileType: type)
        return (file, url)
    }

    /// Asks the device to accept the files, then uploads them one by one.
    private func upload(_ items: [Item], to peer: LocalSendPeer) async throws {
        let check = PeerCertificate(fingerprint: peer.fingerprint, usesHTTPS: peer.usesHTTPS)
        let session = URLSession(configuration: .ephemeral, delegate: check, delegateQueue: nil)
        defer { session.finishTasksAndInvalidate() }

        var request = try Self.request(peer, path: "prepare-upload", timeout: Self.acceptTimeout)
        request.httpBody = device.prepareUpload(items.map(\.file))
        let (answer, status) = try await Self.perform(request, in: session, check: check) { session, request in
            try await session.data(for: request)
        }
        if let failure = LocalSendFailure(prepareUploadStatus: status) { throw failure }
        // 204: the device has nothing to receive, such as files it already has.
        guard status == 200, let accepted = LocalSendSession(response: answer) else { return }

        do {
            for item in items {
                guard let token = accepted.token(for: item.file) else { throw LocalSendFailure.other }
                var upload = try Self.request(peer, path: "upload", timeout: 60 * 60, query: [
                    "sessionId": accepted.id, "fileId": item.file.id, "token": token,
                ])
                upload.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
                let (_, code) = try await Self.perform(upload, in: session, check: check) { session, request in
                    try await session.upload(for: request, fromFile: item.url)
                }
                guard code == 200 else { throw LocalSendFailure.other }
            }
        } catch {
            // Tells the device to stop waiting for the rest. Nothing to do if this fails too.
            if let cancel = try? Self.request(peer, path: "cancel", timeout: 5, query: ["sessionId": accepted.id]) {
                _ = try? await session.data(for: cancel)
            }
            throw error
        }
    }

    private static func request(_ peer: LocalSendPeer, path: String, timeout: TimeInterval,
                                query: [String: String] = [:]) throws -> URLRequest {
        guard let base = peer.baseURL,
              var components = URLComponents(url: base.appending(path: "api/localsend/v2/\(path)"),
                                             resolvingAgainstBaseURL: false) else {
            throw LocalSendFailure.unreachable
        }
        if !query.isEmpty { components.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) } }
        guard let url = components.url else { throw LocalSendFailure.unreachable }
        var request = URLRequest(url: url, timeoutInterval: timeout)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        return request
    }

    /// Runs one request and returns the answer with its status, turning a network error or a
    /// refused certificate into the failure the section names.
    private static func perform(_ request: URLRequest, in session: URLSession, check: PeerCertificate,
                                run: (URLSession, URLRequest) async throws -> (Data, URLResponse)) async throws -> (Data, Int) {
        do {
            let (data, response) = try await run(session, request)
            return (data, (response as? HTTPURLResponse)?.statusCode ?? 0)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw check.refusedCertificate ? LocalSendFailure.untrusted : LocalSendFailure.unreachable
        }
    }
}

/// Accepts the self-signed certificate a LocalSend device makes for itself, but only when its
/// SHA-256 hash is the fingerprint the device announced, so another machine cannot pose as it.
private final class PeerCertificate: NSObject, URLSessionDelegate, @unchecked Sendable {
    // @unchecked: `refused` is written by the session's delegate queue and read after the
    // request fails, under the lock.
    private let fingerprint: String
    private let usesHTTPS: Bool
    private let lock = NSLock()
    private var refused = false

    init(fingerprint: String, usesHTTPS: Bool) {
        self.fingerprint = fingerprint.lowercased()
        self.usesHTTPS = usesHTTPS
    }

    var refusedCertificate: Bool {
        lock.withLock { refused }
    }

    func urlSession(_ session: URLSession, didReceive challenge: URLAuthenticationChallenge)
        async -> (URLSession.AuthChallengeDisposition, URLCredential?) {
        guard usesHTTPS,
              challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
              let trust = challenge.protectionSpace.serverTrust else {
            return (.performDefaultHandling, nil)
        }
        let leaf = (SecTrustCopyCertificateChain(trust) as? [SecCertificate])?.first
        let hash = leaf.map { SHA256.hash(data: SecCertificateCopyData($0) as Data).map { String(format: "%02x", $0) }.joined() }
        guard hash == fingerprint else {
            lock.withLock { refused = true }
            return (.cancelAuthenticationChallenge, nil)
        }
        return (.useCredential, URLCredential(trust: trust))
    }
}

/// A UDP socket in the LocalSend multicast group. It shares the port with any other program
/// bound to it, such as the LocalSend app on this Mac; Network.framework cannot do that.
private final class MulticastSocket: Sendable {
    // Sendable: the descriptor never changes, and the system serializes calls on it.
    let descriptor: Int32

    init?() {
        descriptor = socket(AF_INET, SOCK_DGRAM, 0)
        guard descriptor >= 0 else { return nil }
        var on: Int32 = 1
        let size = socklen_t(MemoryLayout<Int32>.size)
        var address = sockaddr_in(sin_len: UInt8(MemoryLayout<sockaddr_in>.size), sin_family: sa_family_t(AF_INET),
                                  sin_port: UInt16(LocalSendDevice.port).bigEndian,
                                  sin_addr: in_addr(s_addr: INADDR_ANY), sin_zero: (0, 0, 0, 0, 0, 0, 0, 0))
        var membership = ip_mreq(imr_multiaddr: in_addr(s_addr: inet_addr(LocalSendDevice.multicastGroup)),
                                 imr_interface: in_addr(s_addr: INADDR_ANY))
        let joined = setsockopt(descriptor, SOL_SOCKET, SO_REUSEADDR, &on, size) == 0
            && setsockopt(descriptor, SOL_SOCKET, SO_REUSEPORT, &on, size) == 0
            && withUnsafePointer(to: &address, { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                bind(descriptor, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) == 0 } })
            && setsockopt(descriptor, IPPROTO_IP, IP_ADD_MEMBERSHIP, &membership,
                          socklen_t(MemoryLayout<ip_mreq>.size)) == 0
        guard joined else {
            Darwin.close(descriptor)
            return nil
        }
    }

    func send(_ data: Data) {
        var group = sockaddr_in(sin_len: UInt8(MemoryLayout<sockaddr_in>.size), sin_family: sa_family_t(AF_INET),
                                sin_port: UInt16(LocalSendDevice.port).bigEndian,
                                sin_addr: in_addr(s_addr: inet_addr(LocalSendDevice.multicastGroup)),
                                sin_zero: (0, 0, 0, 0, 0, 0, 0, 0))
        let sent = data.withUnsafeBytes { bytes in
            withUnsafePointer(to: &group) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                sendto(descriptor, bytes.baseAddress, bytes.count, 0, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) } }
        }
        if sent < 0 { LocalSendService.log.error("Announcement failed: errno \(errno)") }
    }

    /// One waiting message with its sender's IPv4 address; nil when there is none.
    func receive() -> (Data, String)? {
        var buffer = [UInt8](repeating: 0, count: 4096)
        var sender = sockaddr_in()
        var length = socklen_t(MemoryLayout<sockaddr_in>.size)
        let count = withUnsafeMutablePointer(to: &sender) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
            recvfrom(descriptor, &buffer, buffer.count, MSG_DONTWAIT, $0, &length) } }
        guard count > 0, let text = inet_ntoa(sender.sin_addr) else { return nil }
        return (Data(buffer[..<count]), String(cString: text))
    }

    func close() {
        Darwin.close(descriptor)
    }
}
