# Task: 优化 ProfileDeck 新标签页与最近删除界面
Created: 2026-08-20
Status: completed
Execution Mode: solo

## 目标
为新工作区提供内置默认新标签页，补齐最近删除的永久删除与全部清空能力，并统一收紧工作区侧栏字体层级。

## 计划

### Step 1: 实现内置默认新标签页 [🟡 推荐默认档] [✅ 完成]
- 依赖: 无
- 可并行: 否
- 执行者: lead
- 写入范围:
  - Sources/ProfileDeck/Browser/BrowserTabController.swift
  - Sources/ProfileDeck/Browser/NewTabPage.swift
  - Tests/ProfileDeckCoreTests/ProfileDeckCoreTests.swift
  - .agent/plans/active/2026-0820-profiledeck-new-tab-trash-ui.md
- 关键决策: 保持持久化 URL 为 `about:blank`，由 WebKit 加载本地内置 HTML 新标签页；页面使用截图中的居中标题与 AnyRouter、GitHub、Linux.do 三个快捷入口，不引入远程首页依赖。
- 验收:
  - 新工作区与新增标签页默认显示内置页面。
  - 点击快捷入口可在当前标签页导航。
  - 标签页持久化仍将默认页保存为 `about:blank`。

执行记录：已新增本地 HTML 新标签页，包含浅色/深色适配、居中标题和 AnyRouter、GitHub、Linux.do 快捷入口；`about:blank` 仍作为持久化标识。Debug 构建及现有 10 项测试通过。

### Step 2: 增加最近删除的永久删除与清空 [🔴 必须确认档] [✅ 完成]
- 依赖: Step 1
- 可并行: 否
- 执行者: lead
- 写入范围:
  - Sources/ProfileDeckCore/ProfileDeckState.swift
  - Sources/ProfileDeck/AppModel.swift
  - Sources/ProfileDeck/Sidebar/SidebarView.swift
  - Tests/ProfileDeckCoreTests/ProfileDeckCoreTests.swift
  - .agent/plans/active/2026-0820-profiledeck-new-tab-trash-ui.md
- 关键决策: “永久删除”与“清空”均先弹出危险确认；确认后删除最近删除记录，并调用 WebKit 删除对应 Data Store，账号 Cookie 和网站数据不可恢复。恢复操作改为带图标的明确按钮样式。
- 验收:
  - 每条记录有“恢复”和“永久删除”按钮。
  - 最近删除标题区域有“清空”按钮，空列表时禁用。
  - 永久删除和清空均有不可恢复提示，并只删除对应 Data Store。
  - 核心测试覆盖单项永久删除和全部清空返回的 Data Store UUID。

执行记录：已实现单条永久删除、全部清空、不可恢复确认、带图标的恢复/永久删除按钮和重复操作禁用；AppModel 通过 WebKit 删除对应 Data Store，成功后再移除记录，失败时保留记录并提示。新增 2 项核心测试，当前 12 项测试全部通过。

### Step 3: 调整侧栏字体并完成集成验证 [🟡 推荐默认档] [✅ 完成]
- 依赖: Step 2
- 可并行: 否
- 执行者: lead
- 写入范围:
  - Sources/ProfileDeck/Sidebar/SidebarView.swift
  - README.md
  - dist/ProfileDeck.app/
  - .agent/plans/active/2026-0820-profiledeck-new-tab-trash-ui.md
  - .agent/plans/done/2026-0820-profiledeck-new-tab-trash-ui.md
- 关键决策: 侧栏主体使用紧凑正文，分组/最近删除标题使用辅助字号，工作区名称保留足够识别度；工具继续固定在底部。
- 验收:
  - 工作区、分组和最近删除内容不再使用偏大的默认 List 字号。
  - `swift test`、debug/release build、`git diff --check` 通过。
  - 重新打包并视觉检查新标签页与侧栏布局。

执行记录：已将侧栏主体调整为 13pt、分组/最近删除标题 12pt、辅助信息 11pt，工具保持底部固定。12 项测试、debug/release 构建、ad-hoc 签名和 `git diff --check` 通过；实际启动检查确认新标签页、快捷入口、清空入口、恢复/永久删除按钮及字号层级正确，未执行永久删除。

## 关键上下文
- 当前已有未提交的一键安装脚本、README 安装说明、Cookie 面板顶部对齐和工具区固定底部改动，必须保留并一并验证。
- 现有最近删除记录保留原工作区及 Data Store UUID；普通删除不销毁网站数据，只有新增的永久删除/清空动作会销毁。
- `/Users/boyan/Desktop/SessionDeck.app` 与桌面 `ProfileDeck.app` 均不在本计划自动覆盖范围；只更新项目内 `dist/ProfileDeck.app`。

## 已改动文件汇总
- .agent/plans/active/2026-0820-profiledeck-new-tab-trash-ui.md (计划创建)
- Sources/ProfileDeck/Browser/NewTabPage.swift (Step 1)
- Sources/ProfileDeck/Browser/BrowserTabController.swift (Step 1)
- Sources/ProfileDeckCore/ProfileDeckState.swift (Step 2)
- Sources/ProfileDeck/AppModel.swift (Step 2)
- Sources/ProfileDeck/MainView.swift (Step 2)
- Sources/ProfileDeck/Sidebar/SidebarView.swift (Step 2/3)
- Tests/ProfileDeckCoreTests/ProfileDeckCoreTests.swift (Step 2)
- README.md (Step 3，并保留此前一键安装说明)
- Sources/ProfileDeck/Cookies/CookieManagementView.swift (此前已确认的顶部对齐修正)
- install-macos.sh (此前已确认的一键桌面安装脚本)
