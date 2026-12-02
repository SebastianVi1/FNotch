import FNotchCore
import ServiceManagement

/// FNotch's own login item, as registered with the system.
struct SystemLoginItem: LoginItemService {
    var status: LoginItemStatus {
        switch SMAppService.mainApp.status {
        case .enabled: .enabled
        case .requiresApproval: .requiresApproval
        case .notFound: .notFound
        default: .notRegistered
        }
    }
    func register() throws { try SMAppService.mainApp.register() }
    func unregister() throws { try SMAppService.mainApp.unregister() }
}

extension LaunchAtLogin {
    /// The one instance the Settings window uses, backed by the real system.
    @MainActor static let shared = LaunchAtLogin(service: SystemLoginItem())
}
