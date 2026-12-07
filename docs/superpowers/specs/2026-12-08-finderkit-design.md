# FinderKit 设计

## 目标
开发 macOS 13+ 原生 Finder 增强应用：右键复制绝对路径（多选按行分隔）、在此打开 Terminal、新建空文件。最终提交至 phantomlee404/FinderKit 的 main 分支。

## 方案与取舍
采用 SwiftUI/AppKit 主应用 + Finder Sync 扩展；相比仅用 Automator 服务，支持文件夹空白处菜单、独立启用界面与明确的上下文解析。相比 Finder 注入，使用系统扩展 API，不修改系统进程。此选型由实现者决定，目标是 GitHub 直接分发，不承诺 App Store 审核。

## 边界
扩展保持沙盒化，观察 / 作为菜单范围，不递归扫描、不联网、不加徽标。路径复制由扩展完成；终端与新建文件通过严格校验的 finderkit URL 请求主应用。主应用不启用 App Sandbox，受正常 POSIX/TCC 权限限制，不申请完全磁盘访问。不开 shell、不使用 AppleScript，因此路径中的引号、换行和命令字符不会被执行。未安装 Terminal 时显示错误。

## 行为
- 文件/文件夹右键：复制选择项；单个目录在其内部打开终端/新建文件；普通文件或 app 包使用父目录；多选仅在目标目录一致时开放目录操作。
- 空白处：以当前目录为准，忽略 Finder 残留选择。
- 新建文件：主应用使用原生保存面板输入名称/位置，默认“未命名.txt”，冲突自动建议带序号名称。最后创建使用 O_EXCL，永不覆盖，即使保存面板显示替换选项。
- 对不存在目录、非 file URL、非法请求、权限不足提供错误或禁用菜单。
- 应用展示扩展状态、打开系统扩展设置、操作说明与本地试用按钮。

## 交付与验证
提交可直接打开的 Xcode 工程、可重复生成工程的无依赖 Python 脚本、Swift Package 核心测试、macOS CI、构建/安装脚本、中文 README、MIT License。编译测试和签名状态分别报告；无开发者身份时生成本机 ad-hoc 签名包，正式分发需 Developer ID 和 notarization。系统扩展开关不自动改动，Finder 菜单/Terminal/保存面板需要交互冒烟验收。
