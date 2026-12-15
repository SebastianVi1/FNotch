import Foundation

/// Another device near the user that runs LocalSend and can receive files.
public struct LocalSendPeer: Identifiable, Hashable, Sendable {
    /// Tells the device apart from the others; the certificate's hash when it uses HTTPS.
    public let fingerprint: String
    /// The name the device shows to others, such as "Maria's PC".
    public let alias: String
    /// "mobile", "desktop", "web", "headless" or "server", when the device says.
    public let deviceType: String?
    public let address: String
    public let port: Int
    public let usesHTTPS: Bool

    public var id: String { fingerprint }

    /// Where the device's LocalSend API answers.
    public var baseURL: URL? {
        URL(string: "\(usesHTTPS ? "https" : "http")://\(address):\(port)")
    }

    /// Reads a device's announcement, nil when it is not one or lacks a name or fingerprint.
    public init?(announcement: Data, from address: String) {
        guard let info = try? JSONDecoder().decode(LocalSendInfo.self, from: announcement),
              !info.alias.isEmpty, !info.fingerprint.isEmpty else { return nil }
        fingerprint = info.fingerprint
        alias = info.alias
        deviceType = info.deviceType
        self.address = address
        port = info.port ?? LocalSendDevice.port
        usesHTTPS = (info.networkProtocol ?? "https") == "https"
    }
}

/// The devices found so far, never including this app, sorted by name.
public struct LocalSendPeers: Sendable {
    public private(set) var all: [LocalSendPeer] = []
    private let ownFingerprint: String

    public init(ownFingerprint: String) {
        self.ownFingerprint = ownFingerprint
    }

    /// Adds a device, or updates it when it was already found.
    public mutating func found(_ peer: LocalSendPeer) {
        guard peer.fingerprint != ownFingerprint else { return }
        all.removeAll { $0.fingerprint == peer.fingerprint }
        all.append(peer)
        all.sort { $0.alias.localizedStandardCompare($1.alias) == .orderedAscending }
    }

    /// Forgets every device, so the next search shows only those still there.
    public mutating func clear() {
        all = []
    }
}

/// This app as LocalSend sees it, and the messages it sends in that name.
public struct LocalSendDevice: Sendable {
    /// The port every LocalSend device listens on, and the multicast group they announce to.
    public static let port = 53317
    public static let multicastGroup = "224.0.0.167"
    /// The port named in our announcement. This app does not receive, so nothing listens there:
    /// the devices that answer find it closed and reply on the multicast group instead.
    private static let closedPort = 53318

    public let alias: String
    public let fingerprint: String

    public init(alias: String, fingerprint: String) {
        self.alias = alias
        self.fingerprint = fingerprint
    }

    /// The message that asks the devices nearby to introduce themselves.
    public func announcement() -> Data {
        encode(info(announce: true, port: Self.closedPort))
    }

    /// The request that asks a device to accept these files.
    public func prepareUpload(_ files: [LocalSendFile]) -> Data {
        let request = PrepareUpload(info: info(announce: nil, port: Self.closedPort),
                                    files: Dictionary(uniqueKeysWithValues: files.map { ($0.id, $0) }))
        return encode(request)
    }

    private func info(announce: Bool?, port: Int) -> LocalSendInfo {
        LocalSendInfo(alias: alias, version: "2.0", deviceModel: "Mac", deviceType: "desktop",
                      fingerprint: fingerprint, port: port, networkProtocol: "http",
                      download: false, announce: announce)
    }

    private func encode(_ value: some Encodable) -> Data {
        // These types hold only strings, numbers and booleans, so encoding cannot fail.
        (try? JSONEncoder().encode(value)) ?? Data()
    }
}

/// One file offered to a device.
public struct LocalSendFile: Codable, Equatable, Sendable {
    public let id: String
    public let fileName: String
    public let size: Int
    /// The MIME type, such as "image/png".
    public let fileType: String

    public init(id: String, fileName: String, size: Int, fileType: String) {
        self.id = id
        self.fileName = fileName
        self.size = size
        self.fileType = fileType
    }
}

/// What a device agreed to receive: the session, and the token that allows each file's upload.
public struct LocalSendSession: Equatable, Sendable {
    public let id: String
    private let tokens: [String: String]

    /// Reads the device's answer to the request, nil when it is not one.
    public init?(response: Data) {
        guard let answer = try? JSONDecoder().decode(Answer.self, from: response) else { return nil }
        id = answer.sessionId
        tokens = answer.files
    }

    public func token(for file: LocalSendFile) -> String? {
        tokens[file.id]
    }

    private struct Answer: Decodable {
        let sessionId: String
        let files: [String: String]
    }
}

/// Why a send did not happen.
public enum LocalSendFailure: Error, Equatable, Sendable {
    /// The person at the other device said no.
    case declined
    /// The device is already receiving from someone else.
    case busy
    /// The device did not answer, or went away while sending.
    case unreachable
    /// The device's certificate is not the one it announced, so it may not be that device.
    case untrusted
    case other

    /// What a device's answer status to the request means; nil for the ones that accept.
    public init?(prepareUploadStatus status: Int) {
        switch status {
        case 200, 204: return nil
        case 403: self = .declined
        case 409: self = .busy
        default: self = .other
        }
    }
}

/// The send the section shows: what is going where, and how it ended.
public enum LocalSendTransfer: Equatable, Sendable {
    case idle
    /// Sent to the device and waiting for the person there to accept, then uploading.
    case sending(files: [String], to: String)
    case sent(files: [String], to: String)
    case failed(LocalSendFailure, to: String)

    /// The line the section shows, nil when idle.
    public var message: String? {
        switch self {
        case .idle: nil
        case let .sending(files, device): "Sending \(Self.subject(files)) to \(device)…"
        case let .sent(files, device): "Sent \(Self.subject(files)) to \(device)"
        case let .failed(reason, device):
            switch reason {
            case .declined: "\(device) declined the files"
            case .busy: "\(device) is busy with another transfer"
            case .unreachable: "\(device) did not answer"
            case .untrusted: "\(device) could not be verified"
            case .other: "Could not send to \(device)"
            }
        }
    }

    public var isSending: Bool {
        if case .sending = self { true } else { false }
    }

    private static func subject(_ files: [String]) -> String {
        files.count == 1 ? files[0] : "\(files.count) files"
    }
}

/// The fields LocalSend devices exchange to describe themselves.
private struct LocalSendInfo: Codable {
    let alias: String
    var version: String?
    var deviceModel: String?
    var deviceType: String?
    let fingerprint: String
    var port: Int?
    var networkProtocol: String?
    var download: Bool?
    var announce: Bool?

    enum CodingKeys: String, CodingKey {
        case alias, version, deviceModel, deviceType, fingerprint, port, download, announce
        case networkProtocol = "protocol"
    }
}

private struct PrepareUpload: Encodable {
    let info: LocalSendInfo
    let files: [String: LocalSendFile]
}
