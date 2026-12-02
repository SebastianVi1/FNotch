import Foundation
import Observation

/// What the system says about FNotch's login item.
public enum LoginItemStatus: Sendable {
    case notRegistered
    case enabled
    /// Registered, but the user must approve it in System Settings.
    case requiresApproval
    case notFound
}

/// The system's login item registry. The system, not a saved copy, is the source of truth.
public protocol LoginItemService: Sendable {
    var status: LoginItemStatus { get }
    func register() throws
    func unregister() throws
}

/// Launch at login as the Settings window shows it. Holds no saved state: it only
/// mirrors the system, and re-reads it on `refresh()`.
@MainActor @Observable
public final class LaunchAtLogin {
    public private(set) var status: LoginItemStatus
    public private(set) var errorMessage: String?

    private let service: LoginItemService

    public init(service: LoginItemService) {
        self.service = service
        status = service.status
    }

    public var isOn: Bool { status == .enabled }
    public var needsApproval: Bool { status == .requiresApproval }

    /// Re-reads the system. Call when Settings opens and when the app becomes active.
    public func refresh() {
        status = service.status
    }

    public func setOn(_ on: Bool) {
        do {
            if on { try service.register() } else { try service.unregister() }
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
        refresh()
    }
}
