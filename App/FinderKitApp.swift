import AppKit

/// AppKit owns launch events; no SwiftUI Window scene is created on URL launches.
@main
struct FinderKitApp {
    @MainActor
    static func main() {
        let application = NSApplication.shared
        application.setActivationPolicy(.accessory)
        let coordinator = AppCoordinator()
        let delegate = BackgroundApplicationDelegate(
            didLaunch: { coordinator.installMenus() },
            showSettings: { coordinator.showSettings() },
            handleURL: { coordinator.handleActionURL($0) })
        application.delegate = delegate
        withExtendedLifetime((coordinator, delegate)) { application.run() }
    }
}
