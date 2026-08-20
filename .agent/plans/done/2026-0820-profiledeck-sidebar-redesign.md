# Task: 按参考图重做 ProfileDeck 工作区侧栏
Created: 2026-08-20
Status: completed
Execution Mode: solo

## 目标
将现有紧凑 List 侧栏重构为层级清晰的工作区管理面板，视觉和信息结构对齐用户提供的参考图，同时保留分组拖动、删除恢复和底部工具能力。

## 计划

### Step 1: 重构分组与工作区卡片布局 [🟡 推荐默认档] [✅ 完成]
- 依赖: 无
- 可并行: 否
- 执行者: lead
- 写入范围:
  - Sources/ProfileDeck/Sidebar/SidebarView.swift
  - Sources/ProfileDeck/Sidebar/WorkspaceAvatarView.swift
  - .agent/plans/active/2026-0820-profiledeck-sidebar-redesign.md
- 关键决策: 用 `ScrollView + LazyVStack` 替代原生 `List/Section`，实现可控的间距和选中态；分组标题包含展开箭头、名称、数量徽标和操作入口；工作区使用蓝色圆形文字头像、名称、`系统网络 · N 个标签页` 副标题，选中态使用浅蓝背景与左侧蓝色强调条。
- 验收:
  - 普通分组与未分组均可展开/折叠并显示工作区数量。
  - 工作区名称、副标题、头像和选中态与参考图形成清晰层级。
  - 新建、选择、拖动、跨组移动和删除入口仍可用。

执行记录：已使用 `ScrollView + LazyVStack` 重构工作区树；普通分组和未分组支持展开/折叠与数量徽标，工作区卡片包含蓝色身份头像、网络/标签页副标题、浅蓝选中背景和左侧蓝色强调条，并保留新建、菜单、分组/工作区拖放能力。Debug 构建通过。

### Step 2: 将工具与最近删除改为底部导航 [🟡 推荐默认档] [✅ 完成]
- 依赖: Step 1
- 可并行: 否
- 执行者: lead
- 写入范围:
  - Sources/ProfileDeck/Sidebar/SidebarView.swift
  - Sources/ProfileDeck/Sidebar/RecentDeletionsView.swift
  - Sources/ProfileDeck/MainView.swift
  - .agent/plans/active/2026-0820-profiledeck-sidebar-redesign.md
- 关键决策: 底部固定为 Cookie 管理、最近删除、显示数据目录三项导航；最近删除内容不再挤在工作区树内，改为独立 sheet，保留恢复、永久删除、全部清空和危险确认。
- 验收:
  - 三项工具始终固定在侧栏底部且具有一致行高和图标对齐。
  - 最近删除入口展示数量徽标，打开后可执行恢复、永久删除和清空。
  - 工作区树滚动不影响底部工具位置。

执行记录：已将 Cookie 管理、最近删除和显示数据目录重构为固定底部导航；最近删除入口包含数量徽标，独立 sheet 保留恢复、单项永久删除、全部清空及不可恢复确认。Debug 构建通过。

### Step 3: 集成验证、打包与提交 [🔵 自动档] [✅ 完成]
- 依赖: Step 2
- 可并行: 否
- 执行者: lead
- 写入范围:
  - Sources/ProfileDeck/Browser/BrowserView.swift
  - Sources/ProfileDeck/Browser/NewTabPage.swift
  - Sources/ProfileDeck/Browser/WebViewContainer.swift
  - Sources/ProfileDeck/Sidebar/
  - Sources/ProfileDeck/MainView.swift
  - dist/ProfileDeck.app/
  - .agent/plans/active/2026-0820-profiledeck-sidebar-redesign.md
  - .agent/plans/done/2026-0820-profiledeck-sidebar-redesign.md
- 关键决策: 保留上一轮未提交的网页自适应改动并与侧栏重构一起验证；只更新项目内 `dist/ProfileDeck.app`，不自动安装桌面版本、不 push。
- 验收:
  - `swift test`、debug/release build、`git diff --check` 全部通过。
- 实际启动检查常规窗口与缩小窗口，侧栏无错位、裁切或层级混乱。
- 计划归档并仅提交本任务相关文件。

执行记录：Debug/Release 构建、12 项单元测试、签名校验与 `git diff --check` 均通过；项目内 `dist/ProfileDeck.app` 已更新。真实窗口验证了分组折叠、工作区选中、最近删除 sheet，以及缩小窗口后的网页响应式布局。复核中将系统语义背景色改为稳定浅灰色，并把工作区删除入口收进右键菜单，避免副标题被挤压。

## 关键上下文
- 当前未提交文件 `BrowserView.swift`、`NewTabPage.swift`、`WebViewContainer.swift` 和 `SidebarView.swift` 是上一轮已验证的字体层级与网页自适应修正，必须保留。
- `.agent/plans/done/2026-0820-sessiondeck-workspace-design.md` 是无关未跟踪旧计划，不得纳入本次提交。
- 工作区模型已有名称、标签页数量和稳定 UUID；首版副标题固定显示“系统网络”，不新增代理模型或伪造代理状态。
- 永久删除仍是危险操作；本次只迁移界面，不改变已确认的数据销毁逻辑。

## 已改动文件汇总
- .agent/plans/active/2026-0820-profiledeck-sidebar-redesign.md (计划创建)
- Sources/ProfileDeck/Sidebar/SidebarView.swift (Step 1/2)
- Sources/ProfileDeck/Sidebar/WorkspaceAvatarView.swift (Step 1)
- Sources/ProfileDeck/Sidebar/RecentDeletionsView.swift (Step 2)
- Sources/ProfileDeck/Browser/BrowserView.swift (Step 3，网页容器自适应)
- Sources/ProfileDeck/Browser/NewTabPage.swift (Step 3，新标签页响应式布局)
- Sources/ProfileDeck/Browser/WebViewContainer.swift (Step 3，WebView 跟随窗口缩放)
- dist/ProfileDeck.app/Contents/MacOS/ProfileDeck (Step 3，Release 可执行文件)
