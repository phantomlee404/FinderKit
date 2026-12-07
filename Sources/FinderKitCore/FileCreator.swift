import Foundation
import Darwin

public enum FileCreator {
    public static func validateDirectory(_ directory: URL) throws {
        guard directory.isFileURL, !directory.path.contains("\0"),
              (try? directory.resolvingSymlinksInPath().resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true else {
            throw FinderKitError.invalidDirectory
        }
    }

    /// Exclusive creation is atomic: existing files and symlinks are never truncated.
    @discardableResult
    public static func createEmptyFile(named name: String, in directory: URL) throws -> URL {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              name != ".", name != "..", !name.contains("/"), !name.contains("\0") else {
            throw FinderKitError.invalidFilename
        }
        try validateDirectory(directory)
        let destination = directory.appendingPathComponent(name, isDirectory: false)
        let descriptor = destination.withUnsafeFileSystemRepresentation { path in
            Darwin.open(path!, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW, mode_t(0o666))
        }
        guard descriptor >= 0 else { throw posixError(errno, url: destination) }
        guard Darwin.close(descriptor) == 0 else { throw posixError(errno, url: destination) }
        return destination
    }

    public static func suggestedName(in directory: URL) throws -> String {
        try validateDirectory(directory)
        for index in 1...10_000 {
            let name = index == 1 ? "未命名.txt" : "未命名 \(index).txt"
            let path = directory.appendingPathComponent(name).path
            // lstat also reserves names occupied by dangling symlinks.
            var metadata = stat()
            if lstat(path, &metadata) != 0 {
                let code = errno
                if code == ENOENT { return name }
                throw posixError(code, url: directory)
            }
        }
        throw FinderKitError.noAvailableName
    }

    private static func posixError(_ code: Int32, url: URL) -> NSError {
        NSError(domain: NSPOSIXErrorDomain, code: Int(code), userInfo: [NSFilePathErrorKey: url.path])
    }
}
