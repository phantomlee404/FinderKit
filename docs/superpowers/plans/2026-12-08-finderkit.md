# FinderKit Implementation Plan

> **For agentic workers:** Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** 实现 Finder 三项右键增强并推送 GitHub main。
**Architecture:** 沙盒化 Finder Sync 负责上下文/复制路径；非沙盒主应用通过受限 URL 路由负责系统 Terminal 与保存面板。纯 Foundation/Darwin 核心独立测试。
**Tech Stack:** Swift 5 language mode, SwiftUI, AppKit, FinderSync, macOS 13+, Python 3 工程生成器。
**Spec:** docs/superpowers/specs/2026-12-08-finderkit-design.md

## Global Constraints
- 不注入 Finder，不执行 shell/AppleScript，不覆盖文件，不自动更改系统扩展开关。
- macOS 13+，无第三方运行时或包依赖。
- Github 直接分发；正式签名/公证需用户开发者身份。

## Review Focus
- 空白处残留选择应被忽略；多选不同父目录禁用目录动作。
- Unicode、空格、引号、换行、URL 保留字符应完整往返。
- URL scheme/host/参数重复/相对路径/非本地输入应拒绝。
- 同名文件、软链接、并发创建不得覆盖。
- 未启用扩展、权限不足与冷启动 URL 均应清楚反馈。

### Task 1: 可测核心
Files: Sources/FinderKitCore/{FinderContext,ActionRequest,FileCreator}.swift, Tests/FinderKitCoreTests/*.
Interfaces: FinderContext.init(selectedURLs:targetedURL:isContainer:), copiedPaths, workingDirectory; ActionRequest.init(action:directory:), url, init(url:); FileCreator.createEmptyFile(named:in:), suggestedName(in:).
- [ ] 写上下文/URL/文件安全测试，运行并记录 RED。
- [ ] 实现核心，运行 swift test 直至 GREEN。

### Task 2: App 与扩展集成
Files: App/*, Extension/*, Configuration/*, FinderKit.xcodeproj, Scripts/generate_project.py.
- [ ] 实现原生设置界面、URL 冷启动处理、Terminal 调用与保存面板。
- [ ] 实现三项菜单及禁用逻辑，菜单快照绑定到 NSMenuItem。
- [ ] 生成 Xcode 双 target 与嵌入扩展，运行无签名 Debug/Release 构建。

### Task 3: 分发与验收
Files: Scripts/{build,install}.sh, README.md, .github/workflows/ci.yml, LICENSE.
- [ ] 添加无侵入安装、签名说明、手动验收清单、CI。
- [ ] 跑完整测试、构建、plist/签名/包结构验证；独立 review 并修复问题。
- [ ] 提交、设置 origin/main、推送；远程 SHA 验证。
