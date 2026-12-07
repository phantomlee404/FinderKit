import Foundation

public enum FinderAction: String, CaseIterable { case terminal; case newFile = "new-file" }

/// Narrow IPC vocabulary: no command text, filename, or arbitrary executable can be supplied.
public struct ActionRequest {
    public let action: FinderAction
    public let directory: URL

    public init(action: FinderAction, directory: URL) {
        self.action = action
        self.directory = directory
    }

    public var url: URL? {
        guard directory.isFileURL else { return nil }
        var components = URLComponents()
        components.scheme = "finderkit"
        components.host = action.rawValue
        components.queryItems = [URLQueryItem(name: "path", value: directory.path)]
        return components.url
    }

    public init(url: URL) throws {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              components.scheme == "finderkit", let host = components.host,
              let action = FinderAction(rawValue: host),
              components.user == nil, components.password == nil, components.port == nil,
              components.path.isEmpty, components.fragment == nil,
              let items = components.queryItems, items.count == 1,
              items[0].name == "path", let path = items[0].value,
              path.hasPrefix("/"), !path.contains("\0"), path.utf8.count <= 16_384 else {
            throw FinderKitError.invalidRequest
        }
        self.action = action
        directory = URL(fileURLWithPath: path, isDirectory: true).standardizedFileURL
    }
}

public enum FinderKitError: LocalizedError {
    case invalidRequest, invalidFilename, invalidDirectory, noAvailableName, terminalUnavailable

    public var errorDescription: String? {
        switch self {
        case .invalidRequest: return "无法识别 FinderKit 请求。请从 Finder 右键菜单重试。"
        case .invalidFilename: return "文件名不能为空、. 或 ..，也不能包含 / 或空字符。"
        case .invalidDirectory: return "目标文件夹已不存在，或当前路径不是文件夹。"
        case .noAvailableName: return "无法生成可用文件名，请手动输入一个新名称。"
        case .terminalUnavailable: return "找不到 macOS Terminal 应用。"
        }
    }
}
