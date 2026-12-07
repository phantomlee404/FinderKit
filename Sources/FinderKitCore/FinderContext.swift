import Foundation

/// Immutable menu-time snapshot. Container menus deliberately ignore stale selections.
public struct FinderContext {
    public let itemURLs: [URL]

    public init(selectedURLs: [URL], targetedURL: URL?, isContainer: Bool) {
        let candidates = isContainer ? targetedURL.map { [$0] } ?? [] :
            (selectedURLs.isEmpty ? targetedURL.map { [$0] } ?? [] : selectedURLs)
        var seen = Set<String>()
        itemURLs = candidates.filter { $0.isFileURL && ($0.host == nil || $0.host == "" || $0.host == "localhost") }
            .map { $0.standardizedFileURL }
            .filter { seen.insert($0.path).inserted }
    }

    /// Intentionally raw POSIX paths, not shell commands or percent-encoded file URLs.
    public var copiedPaths: String { itemURLs.map(\.path).joined(separator: "\n") }

    public var workingDirectory: URL? {
        let directories = itemURLs.compactMap { url -> URL? in
            guard let values = try? url.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey]),
                  values.isDirectory != nil else { return nil }
            return values.isDirectory == true && values.isPackage != true ? url : url.deletingLastPathComponent()
        }
        guard directories.count == itemURLs.count, let first = directories.first,
              directories.allSatisfy({ $0.path == first.path }) else { return nil }
        return first
    }
}
