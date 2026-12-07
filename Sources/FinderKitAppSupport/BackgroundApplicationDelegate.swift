import AppKit

/// Separates explicit application opens from background Finder action requests.
@MainActor
final class BackgroundApplicationDelegate: NSObject, NSApplicationDelegate {
    private let didLaunch: () -> Void
    private let showSettings: () -> Void
    private let handleURL: (URL) -> Void
    private var receivedActionURL = false
    private var isReady = false
    private var pendingURLs: [URL] = []

    init(didLaunch: @escaping () -> Void, showSettings: @escaping () -> Void,
         handleURL: @escaping (URL) -> Void) {
        self.didLaunch = didLaunch
        self.showSettings = showSettings
        self.handleURL = handleURL
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        didLaunch()
        isReady = true
        let pending = pendingURLs
        pendingURLs.removeAll()
        for url in pending { handleURL(url) }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        receivedActionURL = true
        if isReady { for url in urls { handleURL(url) } }
        else { pendingURLs.append(contentsOf: urls) }
    }

    func applicationShouldOpenUntitledFile(_ sender: NSApplication) -> Bool { !receivedActionURL }

    func applicationOpenUntitledFile(_ sender: NSApplication) -> Bool {
        showSettings()
        return true
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSettings()
        return false
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}
