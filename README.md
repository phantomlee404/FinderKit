# FinderKit

**让右键，更有用。** 原生、轻量、离线的 macOS Finder 增强工具。

![FinderKit icon](Assets/AppIcon-preview.png)

| 右键操作 | 行为 |
| --- | --- |
| **复制路径** | 复制绝对 POSIX 路径；多选时按行分隔，不添加 shell 引号 |
| **在此打开终端** | 在目标目录打开系统 Terminal；选择普通文件时使用其父目录 |
| **新建文件…** | 原生保存面板输入名称/扩展名，创建空文件并在 Finder 中选中 |

支持文件、文件夹及文件夹空白处菜单。选择多个文件时，只有目标工作目录一致才启用终端/新建文件；`.app` 等包使用父目录。空白处忽略残留选择。真实名称含换行的路径仍原样复制，因此按行拆分这类路径会有歧义。

## 1.0.2 后台运行

FinderKit 现在是 **菜单栏后台工具**，不占 Dock。关闭设置窗口后继续后台运行：

- **复制路径**：直接完成，不唤起 FinderKit 窗口。
- **在此打开终端**：仅唤起 Terminal，不自动打开 FinderKit 设置。
- **新建文件**：仅显示原生保存面板，不在后面创建设置窗口。
- **打开设置**：点击菜单栏 FinderKit 图标 →「FinderKit 设置…」，或主动双击应用。
- **退出后台程序**：通过菜单栏「退出 FinderKit」。系统管理的 Finder 扩展仍在，下一次终端/新建动作可以按需重新唤起后台程序。

不注册登录启动项，不改变用户扩展开关。冷启动和已运行状态都已做真实 Finder 验证；具体边界见 `docs/VERIFICATION.md`。

## 1.0.1 修复说明

修复 1.0.0 中“右键菜单显示正常，但三项操作点击无响应”的问题：Finder 跨进程复制菜单时不保留 `representedObject`，现在用受支持的整数 `tag` 查找扩展进程内的上下文。保留最近 64 份快照，避免其他菜单覆盖当前目标；过期上下文安全拒绝，不会操作错误目录。另修复安装脚本在备份旧版后的中文提示变量解析问题。

已通过真实 Finder 菜单验证复制路径、新建文件与终端启动请求。安装更新后请关闭旧的右键菜单，重新右键操作；必要时在系统设置重新启用扩展，使系统退出旧扩展进程。

## 环境要求

- macOS **13.0+**，Apple Silicon / Intel。
- 构建需要完整 **Xcode 15+**（不是只有 Command Line Tools）、Swift 5.9+、Python 3。
- 无第三方依赖、无联网服务、无遥测、无需管理员权限。

## 快速开始

```bash
git clone git@github.com:phantomlee404/FinderKit.git
cd FinderKit
swift test
./Scripts/build.sh
./Scripts/install.sh
```

构建生成：

```text
build/FinderKit.app          # arm64 + x86_64，本机 ad-hoc 签名
build/FinderKit-macOS.zip    # 同一 app 的压缩包
```

默认安装到 `~/Applications`，也可以 `./Scripts/install.sh /Applications`（目录需要可写）。安装脚本备份已有版本，不自动启用扩展，也不会重启 Finder。不要同时运行 DerivedData、build、Applications 内多个副本，以免系统选中旧扩展。

### 启用右键菜单

1. 首次运行 FinderKit，点击 **去启用**。系统会打开 Finder 扩展管理界面。
2. 打开 **FinderKit** 的开关。新系统通常位于「系统设置 → 通用 → 登录项与扩展 → 扩展 → Finder」；旧系统在「隐私与安全性 → 扩展 → Finder 扩展」。以应用按钮打开的位置为准。
3. 回到 Finder 的普通本地目录，在文件、文件夹或空白处右键。菜单中会出现三项操作。
4. 启用后可关闭设置窗口；程序留在菜单栏后台运行。终端/新建只按需唤起后台处理，不会自动展示设置窗口。

若菜单尚未出现，先新开 Finder 窗口，再手动关闭并重新启用扩展；必要时由用户手动重新启动 Finder。可用 `pluginkit -m -A -D -i com.phantomlee404.FinderKit.FinderSync` 查看注册信息，但**注册成功不等于用户已启用**。搜索结果、最近使用、垃圾篓等虚拟目录未保证支持。

### 本地签名与正式分发

默认使用 ad-hoc 签名，适用于本机开发验证，**不等于 Developer ID 签名或 Apple 公证**。下载到其他 Mac 的 zip 可能被 Gatekeeper 拦截；建议从源码在目标机器构建。不要通过关闭 SIP、Gatekeeper 或删除隔离属性来安装。

拥有 Developer ID 时，可以在本机钥匙串配置后运行：

```bash
SIGNING_IDENTITY='Developer ID Application: Your Name (TEAMID)' ./Scripts/build.sh
xcrun notarytool submit build/FinderKit-macOS.zip --keychain-profile YOUR_PROFILE --wait
xcrun stapler staple build/FinderKit.app
spctl --assess --type execute --verbose=2 build/FinderKit.app
# 公证票据附加后重新打包，而不是继续分发旧 zip：
ditto -c -k --sequesterRsrc --keepParent build/FinderKit.app build/FinderKit-notarized.zip
```

签名/公证凭证不要提交到仓库。此项目未按 Mac App Store 审核要求设计，不能直接承诺上架。

## 开发

直接打开 `FinderKit.xcodeproj`，选择 **FinderKit** scheme 构建。主应用会嵌入 `FinderKitExtension.appex`。Xcode 工程已提交，**不需要 XcodeGen 或 CocoaPods**。

```bash
# 修改源文件清单后重复生成，内容稳定、无第三方 Python 包
python3 Scripts/generate_project.py

# 单元测试（不修改系统扩展开关、不接触剪贴板）
swift test

# 本机构建与打包；同时生成 Intel/Apple Silicon 切片
./Scripts/build.sh

# Debug 构建
CONFIGURATION=Debug ./Scripts/build.sh

# 可选：重绘原创图标（需要 macOS AppKit、sips、iconutil）
./Scripts/generate_icon.sh
```

CI 在 macOS runner 上执行核心测试、Python/脚本检查和 universal Release 构建，上传 ad-hoc 签名 zip。CI 不会提供 Developer ID 公证。

```text
App/                        惰性 SwiftUI 设置界面、菜单栏、Terminal/保存面板
Sources/FinderKitAppSupport/ AppKit 后台生命周期、冷启动 URL 排队与显式设置入口
Extension/                  Finder Sync 菜单、tag 上下文快照与动作派发
Sources/FinderKitCore/       上下文解析、受限 URL 协议、安全空文件创建
Tests/FinderKitCoreTests/    真实临时目录测试与 URL 测试
Tests/FinderKitMenuTests/    菜单跨进程动作及非激活启动配置测试
Tests/FinderKitAppSupportTests/ 后台冷/热启动与窗口生命周期回归测试
Configuration/              两个 target 的 Info.plist 与扩展沙盒 entitlement
Scripts/                    可重复工程生成、构建、安装与图标生成
FinderKit.xcodeproj/         双 target 原生 Xcode 工程与共享 scheme
docs/                       设计、计划与验收记录
```

## 安全与权限设计

- 使用 Apple **Finder Sync** API，不注入、不修改 Finder，不设置全局快捷键。
- 扩展有独立 **App Sandbox**，仅负责菜单/剪贴板。`directoryURLs = /` 表示菜单观察范围，**不递归扫描磁盘，也不授予文件访问权限**。
- 主应用未启用 App Sandbox，由正常用户权限与 macOS TCC 控制。终端/新建操作从扩展经 `finderkit://terminal?path=…` 或 `finderkit://new-file?path=…` 转交主应用。
- URL 仅接受这两个动作和一个绝对 `path` 参数；拒绝未知/重复参数、用户名、端口、片段、空字符等。不接受文件内容、任意命令或可执行程序。自定义 URL 并非经过身份认证的 IPC，其他应用也可能唤起它；新建文件始终需要保存面板确认，终端请求仅打开目录。
- Terminal 使用 `NSWorkspace` 打开目录文档，不拼接 shell 命令，不使用 AppleScript，也不申请自动化权限。
- 新建使用 POSIX `O_CREAT | O_EXCL | O_NOFOLLOW`，现有文件/软链接永不覆盖。即使在保存面板选择已有文件并确认“替换”，也会安全报错而不是替换。
- 受保护或无写入权限的目录会提示错误。没有请求完全磁盘访问，也不试图绕过系统权限。
- 日志不记录文件路径，不上传文件数据。复制路径会按用户操作覆盖系统剪贴板。

## 手动验收

请在一个可写的临时目录操作：

- [ ] 文件/文件夹右键复制路径，粘贴到文本编辑器；核对中文、空格、引号。
- [ ] 多选两文件，确认按顺序每行一个路径；不同工作目录时目录操作禁用。
- [ ] 先选中文件，再在空白处右键；新建位置应是当前文件夹。
- [ ] 文件夹右键打开终端，Terminal 手动运行 `pwd` 确认位置；普通文件使用父目录。
- [ ] 新建 `hello.md`，确认空文件被选中；取消面板不创建文件。
- [ ] 试图新建同名文件或软链接同名文件，原内容必须保持不变。
- [ ] 退出主应用后再次右键新建，确认冷启动仍弹出保存面板。
- [ ] 关闭扩展开关，菜单消失；重新启用后恢复。
- [ ] 无写入权限或受 TCC 保护的位置，出现清楚的错误而不静默失败。

自动测试与构建结果见 `docs/VERIFICATION.md`；不要将编译成功理解为真实 Finder 菜单已通过所有交互验收。

## 卸载与回滚

先在系统设置关闭 FinderKit 扩展，再退出主应用，将安装位置的 `FinderKit.app` 移到废纸篓。无后台 daemon、启动项或系统补丁。安装脚本生成的 `FinderKit.backup.*.app` 是旧版本备份，回滚时退出新版本、移走它并将备份改回 `FinderKit.app`；不需要的备份可自行删除。构建脚本也保留最近一次 `build/FinderKit.previous.app`。

## 技术依据

- [Apple Finder Sync 编程指南](https://developer.apple.com/library/archive/documentation/General/Conceptual/ExtensibilityPG/Finder.html)：扩展入口、菜单上下文与目录观察机制。Apple 将其定位为文件同步相关扩展；本项目作为直接分发的工具使用，不声称通用 Finder 增强是 App Store 保证支持的用途。
- [FIFinderSyncController](https://developer.apple.com/documentation/findersync/fifindersynccontroller)：启用状态与系统管理入口。
- [NSWorkspace](https://developer.apple.com/documentation/appkit/nsworkspace)：系统应用与目录打开。

## License

MIT，见 [LICENSE](LICENSE)。
