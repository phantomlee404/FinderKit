# 验证记录

## 1.0.2 后台运行验收（2026-12-08）

### 实现与自动验证

- 移除启动即创建窗口的 SwiftUI Window Scene，使用 AppKit agent 生命周期。Info.plist `LSUIElement=true`，activation policy 为 accessory；关闭设置窗口不退出后台程序。
- 设置窗口只在主动打开应用、显式 reopen 或菜单栏设置命令时惰性创建，不参与窗口恢复。
- Finder URL 启动配置 `activates=false`、`addsToRecentItems=false`；Terminal 本身仍正常激活，新建仅展示保存面板。
- 冷启动早到的 URL 在应用初始化完成后按序处理，不用定时隐藏窗口的方式掩盖启动闪烁。
- **31 个 Swift/XCTest 全部通过**。新增回归覆盖 launch/URL 到达先后顺序、初始化排队、新建不展示设置、显式打开/重开设置、关闭后保持运行、启动不激活主应用。关键用例均观察 RED → GREEN。
- **2 个 Python 回归测试通过**；universal Release、Debug 构建及严格 ad-hoc 签名验证通过。zip 与安装 app 都是 1.0.2 / build 3，并确认 LSUIElement=true。

### 已安装的真实 Finder 验收

最终包已替换 `/Applications/FinderKit.app`，旧版保留备份。未重启 Finder、未改扩展开关；重载旧扩展进程后刷新已启用的注册，确认菜单只显示一组三项操作。

1. **冷启动新建：通过。** 操作前主应用进程不存在。真实 Finder 右键新建后只出现 NSSavePanel；创建 `FinderKit-background-smoke.txt`，Finder 选中该 0-byte 文件。
2. **冷启动终端：后台链路通过。** 再次退出主应用后，从真实 Finder 菜单请求终端；新进程收到该动作，未创建或显示设置窗口。Terminal 的系统打开实现未修改，本轮未读取实际 pwd。
3. **后台热启动新建/取消：通过。** 同一后台进程再次接到新建请求，仅显示保存面板；取消不创建文件，也不出现设置页。
4. **主动设置入口与后台存活：通过。** 主动打开应用能显示设置；关闭设置后进程继续运行。设置通过菜单栏入口或主动打开应用访问。

应用自身的无路径 presentation 日志证实：冷新建进程、独立冷终端进程均报告 `settings window exists: false, visible: false`，且没有 Creating settings window 事件；后续热新建也保持 false。日志不记录请求路径。读取无窗口 agent 的某些 UI 自动化方法会主动发送 reopen，因此验收避免用这种方法制造“设置弹出”的假象。

### 仍保留的边界

本轮为作者自审与真实交互验证，没有声称新增独立 reviewer 审查。macOS 13/Intel 实机、正式 Developer ID 签名/公证仍未完成；不能把 universal 编译当成实机验收。后台模式不新增开机启动项，不隐藏用户主动打开的设置窗口。

---

## 1.0.1 右键无响应修复（2026-12-08）

### 根因与修复

- 真实旧版 Finder 中复现：菜单存在，点击新建文件无保存面板。
- 1.0.0 将路径/目录放在 `NSMenuItem.representedObject`，Finder 复制菜单后该字段丢失，三个回调的 guard 均返回。
- 改为 Finder 支持的 `tag` 与扩展进程内部上下文缓存关联，保留最近 64 个菜单快照；过期/未知 tag 安全失败，绝不回退到另一个目录。保留 principal object 上的 Objective-C selectors，不能依赖复制前的 item.target。
- 为失败动作增加不包含路径的日志和声音反馈。
- 更新安装时同时发现 `set -u` 下 `$backup（…` 被旧 Bash 解析为无效变量：改为 `${backup}（…`。旧安装已备份，更新流程已完成。

### 自动验证

- **25 个 Swift/XCTest 全部通过**，新增 5 项真实 AppKit 菜单动作测试，模拟 Finder 仅复制支持的字段、丢弃 representedObject 与 target。修复前复制路径/终端/新建测试 RED，修复后 GREEN。
- **2 个 Python 回归测试通过**：跨目录工程字节一致性；替换旧 app 时保留备份并安装新版（替换 OS codesign/open 边界，测试不碰真实 Applications）。安装测试已观察 RED → GREEN。
- Universal Release 构建通过，主应用与扩展均含 arm64、x86_64；ad-hoc 签名严格验证通过。
- 安装到 `/Applications/FinderKit.app`，版本 **1.0.1 / build 2**；仅结束旧 FinderKit 扩展进程，使系统加载新版。未重启 Finder，未更改扩展开关。
- pluginkit 显示已启用、注册的 1.0.1 扩展来自上述安装位置。

### 真实 Finder 交互验证

- **右键新建文件：通过。** 从文件菜单点击新建，主应用保存面板弹出；创建 `FinderKit-右键修复验收.txt`，应用反馈成功，文件系统检查为 0 bytes。
- **右键复制路径：通过。** 在新建验收文件上右键复制；粘贴到 Finder 的前往文件夹输入框，读回内容与验收文件绝对路径完全一致。
- **右键打开终端：请求链路通过。** 退出主应用后，从真实 Finder 菜单点击，主应用冷启动，界面显示 NSWorkspace 成功回调及目标目录。仍未进入 Terminal 核对实际 pwd。
- **空白处新建：通过。** 在空目录 `menu-blank-smoke` 右键新建，保存面板位置正确；取消后目录仍为空。
- 交互产生的文件仅位于本次工作的 work 临时目录，没有改动用户原有文件。

### 本轮审查与边界

本轮独立 reviewer 工具调用失败，采用作者单独自审，未声称完成第二次独立审查。自审检查 principal selector 转发、tag 快照上限/过期、系统边界注入与打包源文件清单；实际 Finder 交互验证补齐之前缺失的端到端覆盖。macOS 13/Intel 实机、Terminal 实际 pwd、正式签名与公证仍未验收。

---

# 1.0.0 初始历史验证（以下不是 1.0.1 的最终状态）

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
