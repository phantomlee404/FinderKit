import AppKit
import FinderSync
import OSLog

final class FinderSync: FIFinderSync {
    private let logger = Logger(subsystem: "com.phantomlee404.FinderKit.FinderSync", category: "Menu")
    private lazy var actions = FinderMenuActions(writePaths: { paths in
        NSPasteboard.general.clearContents()
        return NSPasteboard.general.setString(paths, forType: .string)
    }, openURL: { NSWorkspace.shared.open($0) })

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
        default: return nil
        }
        let controller = FIFinderSyncController.default()
        let context = FinderContext(selectedURLs: controller.selectedItemURLs() ?? [],
                                    targetedURL: controller.targetedURL(), isContainer: isContainer)
        return actions.makeMenu(context: context, target: self, copyAction: #selector(copyPaths(_:)),
                                terminalAction: #selector(openTerminal(_:)), newFileAction: #selector(newFile(_:)))
    }

    // Finder calls selectors on this principal object, not an arbitrary item.target.
    @objc private func copyPaths(_ sender: NSMenuItem) {
        logger.info("Finder command received: copy-path")
        reportResult(actions.copyPaths(from: sender))
    }

    @objc private func openTerminal(_ sender: NSMenuItem) {
        logger.info("Finder command received: terminal")
        reportResult(actions.open(.terminal, from: sender))
    }

    @objc private func newFile(_ sender: NSMenuItem) {
        logger.info("Finder command received: new-file")
        reportResult(actions.open(.newFile, from: sender))
    }

    private func reportResult(_ succeeded: Bool) {
        if succeeded { logger.info("Finder command dispatched successfully") }
        else {
            logger.error("Finder command failed: missing context, pasteboard failure, or app launch failure")
            NSSound.beep()
        }
    }
}
