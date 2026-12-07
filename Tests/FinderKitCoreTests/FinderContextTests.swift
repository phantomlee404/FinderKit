import XCTest
@testable import FinderKitCore

final class FinderContextTests: XCTestCase {
    private var root: URL!
    override func setUpWithError() throws {
        root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }
    override func tearDownWithError() throws { try FileManager.default.removeItem(at: root) }

    func testContainerIgnoresStaleSelection() {
        let context = FinderContext(selectedURLs: [root.appendingPathComponent("stale")], targetedURL: root, isContainer: true)
        XCTAssertEqual(context.copiedPaths, root.path)
        XCTAssertEqual(context.workingDirectory?.path, root.path)
    }
    func testFileUsesParentDirectoryAndDeduplicatesPaths() throws {
        let file = root.appendingPathComponent("空 格 ' ;$().txt")
        try Data().write(to: file)
        let context = FinderContext(selectedURLs: [file, file], targetedURL: root, isContainer: false)
        XCTAssertEqual(context.copiedPaths, file.path)
        XCTAssertEqual(context.workingDirectory?.path, root.path)
    }
    func testMultiSelectionCopiesInOrderButDisablesDifferentDirectories() throws {
        let a = root.appendingPathComponent("a")
        let b = root.appendingPathComponent("b")
        try FileManager.default.createDirectory(at: a, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: b, withIntermediateDirectories: true)
        let context = FinderContext(selectedURLs: [a, b], targetedURL: root, isContainer: false)
        XCTAssertEqual(context.copiedPaths, a.path + "\n" + b.path)
        XCTAssertNil(context.workingDirectory)
    }
    func testMultiFilesInSameDirectoryUseCommonParent() throws {
        let files = ["a", "b"].map { root.appendingPathComponent($0) }
        for file in files { try Data().write(to: file) }
        XCTAssertEqual(FinderContext(selectedURLs: files, targetedURL: root, isContainer: false).workingDirectory?.path, root.path)
    }
    func testFolderIsUsedDirectlyButApplicationPackageUsesParent() throws {
        let app = root.appendingPathComponent("Demo.app")
        try FileManager.default.createDirectory(at: app, withIntermediateDirectories: true)
        XCTAssertEqual(FinderContext(selectedURLs: [root], targetedURL: root, isContainer: false).workingDirectory?.path, root.path)
        XCTAssertEqual(FinderContext(selectedURLs: [app], targetedURL: root, isContainer: false).workingDirectory?.path, root.path)
    }
    func testContainerInsideApplicationPackageUsesThePackageDirectory() throws {
        let app = root.appendingPathComponent("Demo.app")
        try FileManager.default.createDirectory(at: app, withIntermediateDirectories: true)
        let context = FinderContext(selectedURLs: [], targetedURL: app, isContainer: true)
        XCTAssertEqual(context.workingDirectory?.path, app.path)
    }
    func testDirectorySymlinkUsesLinkedDirectoryAndPreservesCopiedPath() throws {
        let folder = root.appendingPathComponent("actual")
        let link = root.appendingPathComponent("shortcut")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: folder)
        let context = FinderContext(selectedURLs: [link], targetedURL: root, isContainer: false)
        XCTAssertEqual(context.copiedPaths, link.path)
        XCTAssertEqual(context.workingDirectory?.path, link.path)
    }
    func testFileAndPackageSymlinksUseOriginalParentDirectory() throws {
        let package = root.appendingPathComponent("Demo.app")
        let file = root.appendingPathComponent("notes.txt")
        try FileManager.default.createDirectory(at: package, withIntermediateDirectories: true)
        try Data().write(to: file)
        for (index, target) in [package, file].enumerated() {
            let link = root.appendingPathComponent("shortcut-\(index)")
            try FileManager.default.createSymbolicLink(at: link, withDestinationURL: target)
            let context = FinderContext(selectedURLs: [link], targetedURL: root, isContainer: false)
            XCTAssertEqual(context.workingDirectory?.path, root.path)
            XCTAssertEqual(context.copiedPaths, link.path)
        }
    }
    func testDanglingSymlinkCanBeCopiedButDisablesDirectoryActions() throws {
        let link = root.appendingPathComponent("dangling")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: root.appendingPathComponent("missing"))
        let context = FinderContext(selectedURLs: [link], targetedURL: root, isContainer: false)
        XCTAssertEqual(context.copiedPaths, link.path)
        XCTAssertNil(context.workingDirectory)
    }
    func testAbsentAndRemoteContextsAreDisabled() {
        XCTAssertNil(FinderContext(selectedURLs: [], targetedURL: nil, isContainer: false).workingDirectory)
        let remote = URL(string: "https://example.invalid/file")!
        XCTAssertEqual(FinderContext(selectedURLs: [remote], targetedURL: nil, isContainer: false).copiedPaths, "")
        XCTAssertNil(FinderContext(selectedURLs: [remote], targetedURL: nil, isContainer: false).workingDirectory)
    }
}
