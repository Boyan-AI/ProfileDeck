# Task: 从头重建 ProfileDeck macOS 客户端
Created: 2026-08-20
Status: completed
Execution Mode: solo

## 目标
从零构建一个可本地运行、可测试、可打包的 macOS 14+ 通用多账号浏览器 MVP，实现独立网站数据工作区、标签页、分组拖动排序、删除恢复和 Cookie 管理。

## 计划

### Step 1: 初始化 Swift 工程与构建骨架 [🟡 推荐默认档] [✅ 已完成]
- 依赖: 无
- 可并行: 否
- 执行者: lead
- 写入范围:
  - Package.swift
  - Sources/
  - Tests/
  - Resources/
  - scripts/
  - README.md
  - .gitignore
  - design/sessiondeck-design-spec.md
  - design/sessiondeck-interactive-prototype.html
  - .agent/plans/active/2026-0820-profiledeck-rebuild.md
- 关键决策: 使用 Swift 6.3 + SwiftUI + WebKit 的 Swift Package，不手写脆弱的 Xcode `pbxproj`；最低 macOS 14。产品名为 `ProfileDeck`，使用独立 Bundle ID `com.by.ProfileDeck` 和独立数据目录，不读取或覆盖旧版 SessionDeck 数据。同步更新现有设计稿的展示名称，但保留文件名作为需求来源记录。版本库仅通过标准 Git 命令初始化和维护。
- 验收:
  - `swift package describe` 成功。
  - 最小 SwiftUI 应用可通过 `swift build`。
  - Git 仓库初始化完成，但不 push。

执行记录：已创建 Swift Package、SwiftUI 最小应用、核心库、测试、Info.plist、构建脚本和 README；通过 `swift package describe`、`swift build`、`swift test`，并初始化 Git。Swift 命令使用 `/tmp/profiledeck-swift-cache` 绕过本机缓存目录权限限制。

### Step 2: 实现领域模型、持久化与排序规则 [🟡 推荐默认档] [✅ 已完成]
- 依赖: Step 1
- 可并行: 否
- 执行者: lead
- 写入范围:
  - Sources/ProfileDeckCore/
  - Tests/ProfileDeckCoreTests/
  - .agent/plans/active/2026-0820-profiledeck-rebuild.md
- 关键决策: JSON 版本化持久化到 Application Support；工作区保存稳定 UUID、WebKit Data Store UUID、分组归属、顺序及标签页；最近删除保留原分组和原顺序，恢复前不删除网站数据。
- 验收:
  - 覆盖组内排序、跨组移动、分组排序、仅删分组、删除并恢复的单元测试。
  - 覆盖持久化编码、解码和损坏文件回退测试。

执行记录：已实现版本化领域模型、稳定 Data Store UUID、分组/工作区排序、仅删分组、删除恢复和独立 Application Support JSON 持久化。`swift test` 共 7 项核心测试通过；测试曾发现并修复分组移动后旧 order 覆盖新顺序的问题。

### Step 3: 实现 WebKit 独立会话与标签页浏览器 [🟡 推荐默认档] [✅ 已完成]
- 依赖: Step 2
- 可并行: 否
- 执行者: lead
- 写入范围:
  - Sources/ProfileDeck/Browser/
  - Sources/ProfileDeck/AppModel.swift
  - Sources/ProfileDeck/ProfileDeckApp.swift
  - Tests/ProfileDeckCoreTests/
  - .agent/plans/active/2026-0820-profiledeck-rebuild.md
- 关键决策: 每个工作区通过 macOS 14 的 `WKWebsiteDataStore(forIdentifier:)` 使用独立持久网站数据；同一工作区多个标签页复用同一 Data Store。首版支持新建/关闭/切换标签页、地址导航、前进、后退和刷新。
- 验收:
  - 应用可加载网页并更新标题、URL 和导航状态。
  - 不同工作区使用不同 Data Store UUID。
  - 标签页状态可持久化并在重启后恢复 URL。

执行记录：已实现按工作区稳定 UUID 创建 `WKWebsiteDataStore(forIdentifier:)` 的 WebKit 会话、标签页新增/关闭/切换、地址导航、搜索、前进后退刷新，以及标题、URL、导航状态和选中标签持久化。不同工作区 Data Store 与标签页恢复测试通过。

### Step 4: 实现工作区侧栏与已确认交互 [🟡 推荐默认档] [✅ 已完成]
- 依赖: Step 3
- 可并行: 否
- 执行者: lead
- 写入范围:
  - Sources/ProfileDeck/Sidebar/
  - Sources/ProfileDeck/MainView.swift
  - Sources/ProfileDeck/AppModel.swift
  - .agent/plans/active/2026-0820-profiledeck-rebuild.md
- 关键决策: 按已确认 HTML 原型实现 Dub 风格侧栏；支持工作区组内排序、跨组移动、普通分组排序；“未分组”固定置底。删除非空分组时弹窗选择仅删分组、删除分组和工作区或取消。
- 验收:
  - 拖动反馈包含目标高亮与插入位置。
  - 删除分组和工作区进入最近删除，恢复时重建原分组及顺序。
  - 删除与拖动不改变 Data Store UUID、标签页及账号数据。

执行记录：已实现普通分组与固定置底的未分组、组内/跨组工作区拖动、分组拖动、目标高亮和插入线、非空分组三选一确认、单工作区删除及最近删除恢复。恢复逻辑按保存位置插入，避免 UUID 排序影响原顺序；10 项核心测试通过。

### Step 5: 实现 Cookie 管理与数据目录入口 [🟡 推荐默认档] [✅ 已完成]
- 依赖: Step 4
- 可并行: 否
- 执行者: lead
- 写入范围:
  - Sources/ProfileDeck/Cookies/
  - Sources/ProfileDeck/MainView.swift
  - Sources/ProfileDeck/AppModel.swift
  - .agent/plans/active/2026-0820-profiledeck-rebuild.md
- 关键决策: Cookie 管理按工作区读取对应 `WKHTTPCookieStore`，默认隐藏值，支持搜索、单条删除和清空工作区；“显示数据目录”只打开新应用自己的 Application Support 目录。
- 验收:
  - Cookie 列表、搜索、显示值、删除和清空操作可用。
  - 数据目录入口不会指向旧版应用目录。

执行记录：已实现按工作区 Data Store 读取 Cookie、名称/域名/路径/值搜索、默认掩码显示、单条删除、当前工作区清空确认，以及 Finder 显示 `Application Support/ProfileDeck` 数据目录入口。构建与 10 项核心测试通过。

### Step 6: 集成验证与本地应用打包 [🔵 自动档] [✅ 已完成]
- 依赖: Step 5
- 可并行: 否
- 执行者: lead
- 写入范围:
  - scripts/build-app.sh
  - Resources/Info.plist
  - dist/ProfileDeck.app/
  - Tests/
  - .agent/plans/active/2026-0820-profiledeck-rebuild.md
- 关键决策: 只在项目 `dist/` 生成本地 ad-hoc 签名应用，不覆盖桌面的旧版 `SessionDeck.app`，不部署、不发布。
- 验收:
  - `swift test`、`swift build -c release` 全部通过。
  - `scripts/build-app.sh` 生成可启动的 `dist/ProfileDeck.app`。
  - 手动检查工作区隔离、标签页、拖动、删除、恢复和 Cookie 管理主流程。

执行记录：已通过 debug/release 构建与测试，`scripts/build-app.sh` 生成并 ad-hoc 签名 `dist/ProfileDeck.app`；`codesign --verify`、Info.plist lint、Mach-O 检查和 `git diff --check` 通过。经授权手动启动后验证窗口、网页导航、标签页新增/关闭、分组创建、Cookie 列表与值显示切换、数据目录入口；拖动和删除恢复由核心领域测试覆盖。

### Step 7: 文档、归档与自动提交 [🔵 自动档] [✅ 已完成]
- 依赖: Step 6
- 可并行: 否
- 执行者: lead
- 写入范围:
  - README.md
  - .agent/plans/active/2026-0820-profiledeck-rebuild.md
  - .agent/plans/done/2026-0820-profiledeck-rebuild.md
  - 本计划已改动文件
- 关键决策: README 记录架构、数据隔离边界、构建方法、当前限制和后续路线；按 Git 规范使用中文 commit，不 push。
- 验收:
  - `git diff --name-only` 与计划改动汇总一致。
  - 仅暂存本任务文件并创建中文 commit。
  - 计划状态 completed 且移入 `plans/done/`。

执行记录：README 已补充架构、数据隔离边界、构建方式、当前能力和限制；所有测试、release 构建、签名和手动主流程验证完成。已按 Git 规范准备中文提交，未 push；本计划随后归档到 `plans/done/`。

## 关键上下文
- 当前工作区此前只有 SessionDeck 交互原型与设计规范，没有旧客户端源码；新产品名已确认为 ProfileDeck。
- 本机环境：Apple Swift 6.3.3、Xcode 26.5、macOS SDK 26.5。
- 本地 WebKit SDK 已确认 `WKWebsiteDataStore.dataStoreForIdentifier:` 和 `removeDataStoreForIdentifier:` 从 macOS 14 可用。
- 第一阶段明确不实现：AnyRouter 专用面板、Mihomo 多代理、许可证、书签、下载管理、浏览器扩展、云同步和旧版数据迁移。
- 安全边界：工作区隔离覆盖 WebKit 网站数据；不承诺浏览器指纹、防关联、DNS 或出口 IP 隔离。
- 旧版 `/Users/boyan/Desktop/SessionDeck.app` 保持原样；ProfileDeck 的替换或安装必须另行确认。

## 已改动文件汇总
- .agent/plans/active/2026-0820-profiledeck-rebuild.md (计划创建与命名更新)
- Package.swift
- Sources/ProfileDeckCore/ProfileDeckCore.swift
- Sources/ProfileDeckCore/ProfileDeckState.swift
- Sources/ProfileDeckCore/ProfileDeckStore.swift
- Sources/ProfileDeck/ProfileDeckApp.swift
- Sources/ProfileDeck/AppModel.swift
- Sources/ProfileDeck/MainView.swift
- Sources/ProfileDeck/Browser/BrowserSession.swift
- Sources/ProfileDeck/Browser/BrowserTabController.swift
- Sources/ProfileDeck/Browser/BrowserView.swift
- Sources/ProfileDeck/Browser/WebViewContainer.swift
- Sources/ProfileDeck/Sidebar/SidebarView.swift
- Sources/ProfileDeck/Cookies/CookieManager.swift
- Sources/ProfileDeck/Cookies/CookieManagementView.swift
- Tests/ProfileDeckCoreTests/ProfileDeckCoreTests.swift
- Resources/Info.plist
- scripts/build-app.sh
- README.md
- .gitignore
- design/sessiondeck-design-spec.md
- design/sessiondeck-interactive-prototype.html
