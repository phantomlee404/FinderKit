import AppKit
import XCTest
import FinderKitCore
@testable import FinderKitMenu

final class FinderMenuActionsTests: XCTestCase {
    private var root: URL!
    override func setUpWithError() throws {
        root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }
    override func tearDownWithError() throws { try FileManager.default.removeItem(at: root) }

    /// Finder transports these supported fields, not representedObject or target.
    private func finderCopy(_ original: NSMenuItem) -> NSMenuItem {
        let copy = NSMenuItem(title: original.title, action: original.action, keyEquivalent: "")
        copy.tag = original.tag
        copy.image = original.image
        copy.isEnabled = original.isEnabled
        copy.state = original.state
        copy.indentationLevel = original.indentationLevel
        XCTAssertNil(copy.representedObject)
        XCTAssertNil(copy.target)
        return copy
    }

    private func menu(_ actions: FinderMenuActions, directory: URL) -> NSMenu {
        actions.makeMenu(context: FinderContext(selectedURLs: [], targetedURL: directory, isContainer: true),
            target: self, copyAction: NSSelectorFromString("copyPaths:"),
            terminalAction: NSSelectorFromString("openTerminal:"), newFileAction: NSSelectorFromString("newFile:"))
    }

    func testCopiedFinderMenuStillCopiesTheOriginalPath() {
        var written: String?
        let actions = FinderMenuActions(writePaths: { written = $0; return true }, openURL: { _ in false })
        let sender = finderCopy(menu(actions, directory: root).items[0])
        XCTAssertTrue(actions.copyPaths(from: sender))
        XCTAssertEqual(written, root.path)
    }

    func testBothDirectoryActionsWorkAfterFinderDropsRepresentedObject() throws {
        var opened: [URL] = []
        let actions = FinderMenuActions(writePaths: { _ in false }, openURL: { opened.append($0); return true })
        let items = menu(actions, directory: root).items
        XCTAssertTrue(actions.open(.terminal, from: finderCopy(items[1])))
        XCTAssertTrue(actions.open(.newFile, from: finderCopy(items[2])))
        XCTAssertEqual(opened.count, 2)
        guard opened.count == 2 else { return }
        let requests = try opened.map(ActionRequest.init(url:))
        XCTAssertEqual(requests.map(\.action), [.terminal, .newFile])
        XCTAssertEqual(requests.map { $0.directory.path }, [root.path, root.path])
    }

    func testOlderMenuRetainsItsOwnContextAfterAnotherMenuIsBuilt() throws {
        let other = root.appendingPathComponent("other", isDirectory: true)
        try FileManager.default.createDirectory(at: other, withIntermediateDirectories: true)
        var written: String?
        let actions = FinderMenuActions(writePaths: { written = $0; return true }, openURL: { _ in false })
        let older = finderCopy(menu(actions, directory: root).items[0])
        let newer = finderCopy(menu(actions, directory: other).items[0])
        XCTAssertNotEqual(older.tag, newer.tag)
        XCTAssertTrue(actions.copyPaths(from: older))
        XCTAssertEqual(written, root.path)
        XCTAssertTrue(actions.copyPaths(from: newer))
        XCTAssertEqual(written, other.path)
    }

    func testUnknownOrExpiredTagCannotTriggerAnAction() {
        var callbacks = 0
        let actions = FinderMenuActions(writePaths: { _ in callbacks += 1; return true },
                                        openURL: { _ in callbacks += 1; return true })
        let unknown = NSMenuItem(title: "", action: nil, keyEquivalent: "")
        unknown.tag = -1
        XCTAssertFalse(actions.copyPaths(from: unknown))
        XCTAssertFalse(actions.open(.terminal, from: unknown))
        let old = finderCopy(menu(actions, directory: root).items[0])
        for _ in 0..<64 { _ = menu(actions, directory: root) }
        XCTAssertFalse(actions.copyPaths(from: old))
        XCTAssertEqual(callbacks, 0)
    }

    func testCallbackFailureIsPropagated() {
        let actions = FinderMenuActions(writePaths: { _ in false }, openURL: { _ in false })
        let items = menu(actions, directory: root).items
        XCTAssertFalse(actions.copyPaths(from: finderCopy(items[0])))
        XCTAssertFalse(actions.open(.newFile, from: finderCopy(items[2])))
    }
}
