import Foundation
import ServiceManagement

/// Wraps `SMAppService.mainApp` with a small state model for the settings UI.
/// Copy is composed in the view so it can follow the in-app language instantly.
@MainActor
public final class LaunchAtLoginManager: ObservableObject {
    @Published public private(set) var isEnabled: Bool = false
    @Published public private(set) var requiresApproval: Bool = false
    @Published public private(set) var errorDetail: String?

    public init() {
        syncState()
    }

    /// Re-reads the system status and clears any stale error, e.g. when Settings opens.
    public func refresh() {
        errorDetail = nil
        syncState()
    }

    private func syncState() {
        let status = SMAppService.mainApp.status
        isEnabled = status == .enabled || status == .requiresApproval
        requiresApproval = status == .requiresApproval
    }

    public func setEnabled(_ enabled: Bool) {
        errorDetail = nil
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            errorDetail = error.localizedDescription
        }
        syncState()
    }

    public func openLoginItemsSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }
}
