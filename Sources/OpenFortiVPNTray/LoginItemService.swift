import ServiceManagement

enum LoginItemService {
    @MainActor
    static func currentStatus() -> SMAppService.Status {
        SMAppService.mainApp.status
    }

    @MainActor
    static func isLaunchAtLoginEnabled() -> Bool {
        SMAppService.mainApp.status == .enabled
    }

    /// Registers or unregisters this app as a login item (requires a proper `.app` bundle).
    @MainActor
    static func setLaunchAtLogin(_ enabled: Bool) throws {
        if enabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }
}
