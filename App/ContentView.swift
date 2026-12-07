import SwiftUI
import AppKit

struct ContentView: View {
    @ObservedObject var model: AppModel
    private let accent = Color(red: 0.30, green: 0.88, blue: 0.74)
    private let timer = Timer.publish(every: 2, on: .main, in: .common).autoconnect()

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            ScrollView {
                VStack(alignment: .leading, spacing: 25) {
                    header
                    setupCard
                    VStack(alignment: .leading, spacing: 12) {
                        Text("少一点操作，多一点顺手。")
                            .font(.system(size: 20, weight: .semibold))
                        Text("三个日常动作，就在 Finder 右键菜单里。")
                            .font(.system(size: 12)).foregroundStyle(.secondary)
                        feature("doc.on.clipboard", title: "复制路径", tag: "COPY PATH",
                                detail: "复制文件或文件夹的完整路径。多选时，每行一个，顺序保持不变。")
                        feature("terminal", title: "在此打开终端", tag: "OPEN TERMINAL",
                                detail: "直接在目标文件夹打开 macOS Terminal，无需拖拽，也不用手动 cd。")
                        feature("doc.badge.plus", title: "新建文件", tag: "NEW FILE",
                                detail: "输入文件名与扩展名，创建一个空文件。重名保护，绝不覆盖。")
                    }
                    HStack(spacing: 10) {
                        Button("试试打开终端", systemImage: "terminal") { model.chooseDirectory(for: .terminal) }
                        Button("试试新建文件", systemImage: "plus") { model.chooseDirectory(for: .newFile) }
                        Spacer()
                    }.buttonStyle(.bordered).disabled(model.isBusy)
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "info.circle").foregroundStyle(accent)
                        Text(model.activity).font(.system(size: 11)).foregroundStyle(.secondary)
                            .textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
                    }
                }.padding(30)
            }
            .background(Color(nsColor: .windowBackgroundColor))
        }
        .preferredColorScheme(.dark)
        .onAppear { model.refreshExtensionStatus() }
        .onReceive(timer) { _ in model.refreshExtensionStatus() }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 24) {
            HStack(spacing: 10) {
                Image(systemName: "square.stack.3d.up.fill")
                    .font(.system(size: 25)).foregroundStyle(accent)
                Text("FinderKit").font(.system(size: 19, weight: .bold))
            }.padding(.top, 22)
            VStack(alignment: .leading, spacing: 6) {
                Text("工作空间").font(.system(size: 10, weight: .medium)).foregroundStyle(.secondary)
                Label("Finder 增强", systemImage: "cursorarrow.click.2")
                    .font(.system(size: 12, weight: .medium)).foregroundStyle(accent)
                    .padding(11).frame(maxWidth: .infinity, alignment: .leading)
                    .background(accent.opacity(0.10), in: RoundedRectangle(cornerRadius: 8))
            }
            Spacer()
            VStack(alignment: .leading, spacing: 8) {
                Label("原生 · 轻量 · 离线", systemImage: "leaf")
                    .font(.system(size: 11)).foregroundStyle(accent)
                Text("不修改 Finder\n不收集任何文件数据")
                    .font(.system(size: 11)).foregroundStyle(.secondary).lineSpacing(4)
                Divider().padding(.vertical, 4)
                Text("FinderKit 1.0.1\nmacOS 13+")
                    .font(.system(size: 10, design: .monospaced)).foregroundStyle(.tertiary).lineSpacing(4)
            }.padding(.bottom, 18)
        }.padding(.horizontal, 18).frame(width: 172)
            .background(Color(red: 0.07, green: 0.09, blue: 0.11))
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("YOUR FINDER, SUPERCHARGED")
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .tracking(2).foregroundStyle(accent)
            Text("让右键，更有用。")
                .font(.system(size: 31, weight: .bold))
            Text("融入你的工作流，而不是打断它。")
                .font(.system(size: 13)).foregroundStyle(.secondary)
        }.padding(.top, 8)
    }

    private var setupCard: some View {
        HStack(alignment: .center, spacing: 14) {
            Image(systemName: model.extensionEnabled ? "checkmark.shield.fill" : "puzzlepiece.extension.fill")
                .font(.system(size: 26)).foregroundStyle(accent)
            VStack(alignment: .leading, spacing: 5) {
                Text(model.extensionEnabled ? "Finder 扩展已启用" : "第一步，启用 Finder 扩展")
                    .font(.system(size: 13, weight: .semibold))
                Text(model.extensionEnabled ? "现在可以在 Finder 文件、文件夹或空白处右键。" : "在系统设置的 Finder 扩展列表中，打开 FinderKit。")
                    .font(.system(size: 11)).foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            Button(model.extensionEnabled ? "管理扩展" : "去启用") { model.openExtensionSettings() }
                .buttonStyle(.plain)
                .font(.system(size: 12, weight: .semibold)).foregroundStyle(.black)
                .padding(.horizontal, 14).padding(.vertical, 9)
                .background(accent, in: RoundedRectangle(cornerRadius: 8))
        }.padding(18)
            .background(accent.opacity(0.07), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(accent.opacity(0.22)))
    }

    private func feature(_ icon: String, title: String, tag: String, detail: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.system(size: 19)).foregroundStyle(accent)
                .frame(width: 42, height: 42)
                .background(accent.opacity(0.09), in: RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(title).font(.system(size: 13, weight: .semibold))
                    Spacer()
                    Text(tag).font(.system(size: 8, design: .monospaced)).tracking(1).foregroundStyle(.tertiary)
                }
                Text(detail).font(.system(size: 11)).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }.padding(15).background(Color.white.opacity(0.035), in: RoundedRectangle(cornerRadius: 12))
    }
}
