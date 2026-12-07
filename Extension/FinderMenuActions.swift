import AppKit
#if SWIFT_PACKAGE
import FinderKitCore
#endif

/// Builds menus and executes the principal extension object's action callbacks.
final class FinderMenuActions {
    // Only the integer tag crosses Finder's XPC menu bridge. Keep data here.
    private var snapshots: [(tag: Int, context: FinderContext)] = []
    private var nextTag = 1
    private let writePaths: (String) -> Bool
    private let openURL: (URL) -> Bool

    init(writePaths: @escaping (String) -> Bool, openURL: @escaping (URL) -> Bool) {
        self.writePaths = writePaths
        self.openURL = openURL
    }

    func makeMenu(context: FinderContext, target: AnyObject,
                  copyAction: Selector, terminalAction: Selector, newFileAction: Selector) -> NSMenu {
        let tag = nextTag
        nextTag = nextTag == Int.max ? 1 : nextTag + 1
        snapshots.append((tag, context))
        if snapshots.count > 64 { snapshots.removeFirst(snapshots.count - 64) }
        let menu = NSMenu(title: "FinderKit")
        menu.autoenablesItems = false
        let copy = item("复制路径", symbol: "doc.on.clipboard", action: copyAction, target: target,
                        tag: tag)
        copy.isEnabled = !context.copiedPaths.isEmpty
        menu.addItem(copy)
        let terminal = item("在此打开终端", symbol: "terminal", action: terminalAction, target: target,
                            tag: tag)
        terminal.isEnabled = context.workingDirectory != nil
        menu.addItem(terminal)
        let create = item("新建文件…", symbol: "doc.badge.plus", action: newFileAction, target: target,
                          tag: tag)
        create.isEnabled = context.workingDirectory != nil
        menu.addItem(create)
        return menu
    }

    private func item(_ title: String, symbol: String, action: Selector, target: AnyObject, tag: Int) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = target
        item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: title)
        item.tag = tag
        return item
    }

    private func context(for sender: NSMenuItem) -> FinderContext? {
        snapshots.first(where: { $0.tag == sender.tag })?.context
    }

    @discardableResult
    func copyPaths(from sender: NSMenuItem) -> Bool {
        guard let context = context(for: sender), !context.copiedPaths.isEmpty else { return false }
        let paths = context.copiedPaths
        return writePaths(paths)
    }

    @discardableResult
    func open(_ action: FinderAction, from sender: NSMenuItem) -> Bool {
        guard let directory = context(for: sender)?.workingDirectory,
              let url = ActionRequest(action: action, directory: directory).url else { return false }
        return openURL(url)
    }
}
