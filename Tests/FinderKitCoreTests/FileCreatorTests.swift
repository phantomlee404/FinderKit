import XCTest
@testable import FinderKitCore

final class FileCreatorTests: XCTestCase {
    private var root: URL!
    override func setUpWithError() throws {
        root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }
    override func tearDownWithError() throws { try FileManager.default.removeItem(at: root) }

    func testCreatesEmptyUnicodeFile() throws {
        let url = try FileCreator.createEmptyFile(named: "笔记 ' $(x).md", in: root)
        XCTAssertEqual(url.lastPathComponent, "笔记 ' $(x).md")
        XCTAssertEqual(try Data(contentsOf: url), Data())
    }
    func testExistingFileIsNeverOverwritten() throws {
        let url = root.appendingPathComponent("notes.txt")
        let original = Data("keep me".utf8)
        try original.write(to: url)
        XCTAssertThrowsError(try FileCreator.createEmptyFile(named: "notes.txt", in: root))
        XCTAssertEqual(try Data(contentsOf: url), original)
    }
    func testSymlinkIsNeverFollowed() throws {
        let target = root.appendingPathComponent("target")
        try Data("original".utf8).write(to: target)
        try FileManager.default.createSymbolicLink(atPath: root.appendingPathComponent("link").path, withDestinationPath: target.path)
        XCTAssertThrowsError(try FileCreator.createEmptyFile(named: "link", in: root))
        XCTAssertEqual(try String(contentsOf: target, encoding: .utf8), "original")
    }
    func testRejectsUnsafeNames() {
        for name in ["", "  ", ".", "..", "../escape", "a/b", "a\0b"] {
            XCTAssertThrowsError(try FileCreator.createEmptyFile(named: name, in: root), name)
        }
    }
    func testSuggestsNextAvailableName() throws {
        XCTAssertEqual(try FileCreator.suggestedName(in: root), "未命名.txt")
        _ = try FileCreator.createEmptyFile(named: "未命名.txt", in: root)
        _ = try FileCreator.createEmptyFile(named: "未命名 2.txt", in: root)
        XCTAssertEqual(try FileCreator.suggestedName(in: root), "未命名 3.txt")
    }
    func testMissingDirectoryAndFileAsDirectoryAreRejected() throws {
        XCTAssertThrowsError(try FileCreator.createEmptyFile(named: "a", in: root.appendingPathComponent("missing")))
        let file = try FileCreator.createEmptyFile(named: "file", in: root)
        XCTAssertThrowsError(try FileCreator.createEmptyFile(named: "a", in: file))
    }
    func testCreatesThroughDirectorySymlinkAndReservesDanglingFilename() throws {
        let folder = root.appendingPathComponent("actual")
        let link = root.appendingPathComponent("shortcut")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: folder)
        let created = try FileCreator.createEmptyFile(named: "via-link.txt", in: link)
        XCTAssertEqual(created.deletingLastPathComponent().path, link.path)
        XCTAssertEqual(try Data(contentsOf: folder.appendingPathComponent("via-link.txt")), Data())
        try FileManager.default.createSymbolicLink(at: folder.appendingPathComponent("未命名.txt"),
            withDestinationURL: folder.appendingPathComponent("missing"))
        XCTAssertEqual(try FileCreator.suggestedName(in: link), "未命名 2.txt")
    }
    func testConcurrentCreationHasExactlyOneWinner() {
        let lock = NSLock()
        var successes = 0
        let directory = root!
        DispatchQueue.concurrentPerform(iterations: 20) { _ in
            if (try? FileCreator.createEmptyFile(named: "race.txt", in: directory)) != nil {
                lock.lock(); successes += 1; lock.unlock()
            }
        }
        XCTAssertEqual(successes, 1)
    }
}
