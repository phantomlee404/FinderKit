# 验证记录

日期：2026-12-08。以下区分自动验证、主应用交互验证与尚未完成的系统集成验收。

## 自动验证

环境：本机 Apple Silicon，Swift 6.3.3，Xcode 26.6（17F113）。工程使用 Swift 5 language mode、macOS 13.0 deployment target。

| 检查 | 结果 |
| --- | --- |
| `swift test` | 20 个 XCTest，0 failures |
| `python3 -m unittest discover -s Scripts/tests -v` | 1 个跨 checkout 工程生成回归测试，通过 |
| `bash -n Scripts/{build,install,generate_icon}.sh` | 通过 |
| `python3 -m py_compile Scripts/generate_project.py` | 通过 |
| `plutil -lint Configuration/* FinderKit.xcodeproj/project.pbxproj` | 通过 |
| Debug Xcode build，关闭签名 | 通过 |
| `./Scripts/build.sh` universal Release | 通过，主程序与 appex 均含 arm64、x86_64 |
| `codesign --verify --deep --strict` | 通过，本机 ad-hoc 签名 |
| 扩展签名 entitlement 检查 | `com.apple.security.app-sandbox = true` |
| `pluginkit` 注册查询 | 系统识别 extension ID；未改动用户启用状态 |
| 同目录与不同目录生成工程 | 字节一致，重复运行不产生差异 |

Xcode 输出的 `Metadata extraction skipped. No AppIntents.framework dependency found.` 是本项目未使用 AppIntents 的工具提示，不是 Swift 编译错误。

## 测试驱动与审查修复

初始 API 骨架运行后测试失败；实现后通过。独立只读审查发现三项 Important，均增加失败回归测试、复现 RED 后修复，再运行完整套件得到 GREEN：

1. 工程 build-file ID 使用绝对 checkout 路径：改为相对路径，跨目录生成回归通过。
2. `.app` 包内部空白菜单落入父目录：保留 container 语义，当前目录直接使用包内部。
3. 目录符号链接被当成文件：用解析目标判断目录/包，复制路径保持原样；有效文件链接使用链接父目录，失效链接禁用目录动作。创建与名称建议也接受有效目录链接。

另外覆盖：Unicode/空格/引号/换行路径往返；未知/重复 URL 参数拒绝；原有文件不覆盖；普通/失效软链接不覆盖；20 次并发创建恰有一次成功。

## 主应用交互冒烟

- 已启动 Release `.app`，检查界面、三项功能说明与“尚未启用扩展”状态。
- “试试新建文件”能选择临时目录、打开原生保存面板、创建中文文件名的 0-byte 文件；应用显示成功路径，文件系统检查确认大小。
- 发送与扩展相同的 `finderkit://new-file?path=…` URL，能打开主应用保存面板并完成创建。
- 退出应用后发送 `finderkit://terminal?path=…`，主应用冷启动处理成功，界面显示 NSWorkspace 的成功回调。**未进入 Terminal 核对实际 `pwd`，不声称其工作目录已实测。**
- 系统扩展开关保持关闭，未安装到用户 Applications、未重启 Finder。

## 尚未完成，需用户验收

- **真实 Finder 扩展运行：** 由用户安装并启用后，检查三个右键菜单、剪贴板写入、扩展进程到主应用的调用，以及空白处上下文。未将主应用 URL 测试冒充此项通过。
- Terminal 的实际 `pwd` 与用户 shell 启动脚本交互。
- 用户机器上的 TCC/只读盘/网络卷/外置盘集成行为。
- macOS 13 与 Intel 实机运行；当前仅验证 deployment target 和两架构编译产物。
- Developer ID 签名、Gatekeeper 在线评估与 Apple notarization。交付 zip 只作本机开发用途。
- GitHub Actions 的服务器执行结果需推送后查看；本记录的构建/测试结果均为本地执行。

## 设计决定与剩余项

- 由实现者选择原生 App + Finder Sync、macOS 13+、固定系统 Terminal；不包含 iTerm、模板编辑器或 App Store 上架。
- 系统开关与权限由用户控制，不自动申请完全磁盘访问。这意味着交付后仍有一次启用和实际 Finder 验收步骤。
- 原始 POSIX 路径不作 shell 转义；名称中本身有换行时，多行复制表示会有歧义，README 已标明。
- 审查的三个 Important 已修复；Minor 的缺失验收文档由本文件补齐。真实 Finder/平台/公证未验证，不作为已完成项目隐瞒。
