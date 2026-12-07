import AppKit
import SwiftUI
import OSLog

/// Settings are constructed lazily, only for explicit user requests.
@MainActor
final class AppCoordinator: NSObject, NSWindowDelegate {
    private let logger = Logger(subsystem: "com.phantomlee404.FinderKit", category: "Presentation")
    private var settingsWindow: NSWindow?
    private var statusItem: NSStatusItem?

    func installMenus() {
        logger.info("Background agent ready")
        let mainMenu = NSMenu()
        let applicationItem = NSMenuItem()
        let applicationMenu = NSMenu(title: "FinderKit")
        applicationMenu.addItem(settingsMenuItem())
        applicationMenu.addItem(.separator())
        applicationMenu.addItem(withTitle: "隐藏 FinderKit", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        applicationMenu.addItem(.separator())
        applicationMenu.addItem(withTitle: "退出 FinderKit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        applicationItem.submenu = applicationMenu
        mainMenu.addItem(applicationItem)

        let editItem = NSMenuItem()
        let edit = NSMenu(title: "编辑")
        edit.addItem(withTitle: "撤销", action: Selector(("undo:")), keyEquivalent: "z")
        let redo = edit.addItem(withTitle: "重做", action: Selector(("redo:")), keyEquivalent: "z")
        redo.keyEquivalentModifierMask = [.command, .shift]
        edit.addItem(.separator())
        edit.addItem(withTitle: "剪切", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "复制", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "粘贴", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "全选", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = edit
        mainMenu.addItem(editItem)
        NSApp.mainMenu = mainMenu

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let image = NSImage(systemSymbolName: "square.stack.3d.up.fill", accessibilityDescription: "FinderKit")
        image?.isTemplate = true
        item.button?.image = image
        item.button?.toolTip = "FinderKit — 后台运行"
        item.button?.setAccessibilityLabel("FinderKit")
        let menu = NSMenu(title: "FinderKit")
        let title = NSMenuItem(title: "FinderKit · 后台运行", action: nil, keyEquivalent: "")
        title.isEnabled = false
        menu.addItem(title)
        menu.addItem(.separator())
        menu.addItem(settingsMenuItem())
        menu.addItem(withTitle: "退出 FinderKit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        item.menu = menu
        statusItem = item
    }

    private func settingsMenuItem() -> NSMenuItem {
        let item = NSMenuItem(title: "FinderKit 设置…", action: #selector(showSettings), keyEquivalent: ",")
        item.target = self
        return item
    }

    func handleActionURL(_ url: URL) {
        logger.info("Finder action received; settings window exists: \(self.settingsWindow != nil), visible: \(self.settingsWindow?.isVisible == true)")
        AppModel.shared.handle(url)
    }

    func windowWillClose(_ notification: Notification) {
        logger.info("Settings window closed; agent remains running")
    }

    @objc func showSettings() {
        logger.info("Settings explicitly requested")
        if settingsWindow == nil {
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 880, height: 680),
                styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                backing: .buffered, defer: false)
            logger.info("Creating settings window")
            window.delegate = self
            window.title = "FinderKit"
            window.titleVisibility = .hidden
            window.titlebarAppearsTransparent = true
            window.isReleasedWhenClosed = false
            window.isRestorable = false
            window.minSize = NSSize(width: 800, height: 620)
            window.appearance = NSAppearance(named: .darkAqua)
            window.contentViewController = NSHostingController(rootView: ContentView(model: AppModel.shared)
                .frame(minWidth: 800, minHeight: 620))
            window.center()
            window.setFrameAutosaveName("FinderKitSettings")
            settingsWindow = window
        }
        settingsWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
