import AppKit
import FinderSync
import OSLog

final class FinderSync: FIFinderSync {
    private let logger = Logger(subsystem: "com.phantomlee404.FinderKit.FinderSync", category: "Menu")

    override init() {
        super.init()
        // Menu scope only; no directory crawling, file reads, or badge observers.
        FIFinderSyncController.default().directoryURLs = [URL(fileURLWithPath: "/", isDirectory: true)]
    }

    override func menu(for menuKind: FIMenuKind) -> NSMenu? {
        let isContainer: Bool
        switch menuKind {
        case .contextualMenuForContainer: isContainer = true
        case .contextualMenuForItems: isContainer = false
        default: return nil // Do not inject actions into toolbar or sidebar contexts.
        }
        let controller = FIFinderSyncController.default()
        let context = FinderContext(selectedURLs: controller.selectedItemURLs() ?? [],
                                    targetedURL: controller.targetedURL(), isContainer: isContainer)
        let menu = NSMenu(title: "FinderKit")
        menu.autoenablesItems = false
        let copy = item("复制路径", symbol: "doc.on.clipboard", action: #selector(copyPaths(_:)), payload: context.copiedPaths)
        copy.isEnabled = !context.copiedPaths.isEmpty
        menu.addItem(copy)
        let directory = context.workingDirectory
        let terminal = item("在此打开终端", symbol: "terminal", action: #selector(openTerminal(_:)), payload: directory)
        terminal.isEnabled = directory != nil
        menu.addItem(terminal)
        let create = item("新建文件…", symbol: "doc.badge.plus", action: #selector(newFile(_:)), payload: directory)
        create.isEnabled = directory != nil
        menu.addItem(create)
        return menu
    }

    private func item(_ title: String, symbol: String, action: Selector, payload: Any?) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: title)
        // Each item owns its immutable snapshot: later Finder events cannot change its target.
        item.representedObject = payload
        return item
    }

    @objc private func copyPaths(_ sender: NSMenuItem) {
        guard let paths = sender.representedObject as? String, !paths.isEmpty else { return }
        NSPasteboard.general.clearContents()
        if !NSPasteboard.general.setString(paths, forType: .string) {
            logger.error("Could not write the general pasteboard")
        }
    }

    @objc private func openTerminal(_ sender: NSMenuItem) { send(.terminal, from: sender) }
    @objc private func newFile(_ sender: NSMenuItem) { send(.newFile, from: sender) }

    private func send(_ action: FinderAction, from sender: NSMenuItem) {
        guard let directory = sender.representedObject as? URL,
              let url = ActionRequest(action: action, directory: directory).url else { return }
        if !NSWorkspace.shared.open(url) {
            logger.error("Could not launch FinderKit; check app installation and URL registration")
        }
    }
}
