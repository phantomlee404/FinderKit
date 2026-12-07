import AppKit
import Combine
import FinderSync

@MainActor
final class AppModel: ObservableObject {
    static let shared = AppModel()
    @Published var extensionEnabled = false
    @Published var activity = "准备就绪。启用扩展后，在 Finder 中右键试试。"
    @Published private(set) var isBusy = false

    func refreshExtensionStatus() { extensionEnabled = FIFinderSyncController.isExtensionEnabled }
    func openExtensionSettings() { FIFinderSyncController.showExtensionManagementInterface() }

    func handle(_ url: URL) {
        do {
            let request = try ActionRequest(url: url)
            try perform(request.action, in: request.directory)
        } catch { report(error) }
    }

    func chooseDirectory(for action: FinderAction) {
        guard !isBusy else { return }
        let panel = NSOpenPanel()
        panel.title = action == .terminal ? "选择要打开终端的文件夹" : "选择新文件的位置"
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.prompt = "选择文件夹"
        NSApp.activate(ignoringOtherApps: true)
        isBusy = true
        panel.begin { [weak self] response in
            guard let self else { return }
            self.isBusy = false
            guard response == .OK, let directory = panel.url else { return }
            do { try self.perform(action, in: directory) } catch { self.report(error) }
        }
    }

    private func perform(_ action: FinderAction, in directory: URL) throws {
        guard !isBusy else {
            activity = "请先完成当前对话框，再执行下一项操作。"
            return
        }
        try FileCreator.validateDirectory(directory)
        switch action {
        case .terminal: try openTerminal(in: directory)
        case .newFile: try showNewFilePanel(in: directory)
        }
    }

    private func openTerminal(in directory: URL) throws {
        guard let application = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Terminal") else {
            throw FinderKitError.terminalUnavailable
        }
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        // Send a folder document to Terminal. No shell string or Apple Events automation.
        NSWorkspace.shared.open([directory], withApplicationAt: application, configuration: configuration) { [weak self] _, error in
            Task { @MainActor in
                if let error { self?.report(error) }
                else { self?.activity = "已在 Terminal 中打开：\(directory.path)" }
            }
        }
    }

    private func showNewFilePanel(in directory: URL) throws {
        let name = try FileCreator.suggestedName(in: directory)
        let panel = NSSavePanel()
        panel.title = "新建文件"
        panel.message = "输入完整文件名（含扩展名）。FinderKit 只创建空文件，不会覆盖已有文件。"
        panel.prompt = "创建"
        panel.directoryURL = directory
        panel.nameFieldStringValue = name
        panel.canCreateDirectories = true
        panel.isExtensionHidden = false
        panel.canSelectHiddenExtension = false
        NSApp.activate(ignoringOtherApps: true)
        isBusy = true
        panel.begin { [weak self] response in
            guard let self else { return }
            defer { self.isBusy = false }
            guard response == .OK, let destination = panel.url else { return }
            do {
                let created = try FileCreator.createEmptyFile(named: destination.lastPathComponent,
                    in: destination.deletingLastPathComponent())
                self.activity = "已创建：\(created.path)"
                NSWorkspace.shared.activateFileViewerSelecting([created])
            } catch { self.report(error) }
        }
    }

    private func report(_ error: Error) {
        activity = "操作失败：\(error.localizedDescription)"
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "FinderKit 无法完成操作"
        alert.informativeText = error.localizedDescription + "\n\n如果是权限问题，请换到有写入权限的文件夹；已有文件不会被覆盖。"
        alert.addButton(withTitle: "好")
        alert.runModal()
    }
}
