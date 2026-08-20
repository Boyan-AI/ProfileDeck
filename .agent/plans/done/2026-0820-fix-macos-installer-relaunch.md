# Task: 修复 macOS 安装脚本覆盖与重启
Created: 2026-08-20
Status: completed
Execution Mode: solo

## 目标
让 `./install-macos.sh` 能可靠退出正在运行的旧版 ProfileDeck、覆盖桌面应用，并启动刚安装的新版本。

## 计划

### Step 1: 修正安装与重启顺序 [🟡 推荐默认档] [✅ 完成]
- 依赖: 无
- 可并行: 否
- 执行者: lead
- 写入范围:
  - install-macos.sh
  - .agent/plans/active/2026-0820-fix-macos-installer-relaunch.md
- 关键决策: 在替换应用包前按固定桌面路径终止旧实例并等待退出；复制完成后用新实例启动方式打开目标应用，避免 Launch Services 激活仍驻留内存的旧进程。
- 验收:
  - 默认执行会覆盖桌面 `ProfileDeck.app` 并启动新进程。
- `--no-open` 仍只安装、不启动。

执行记录：安装产物先复制到桌面隐藏临时目录并完成签名校验；覆盖前退出全部 ProfileDeck 实例，5 秒超时后才强制终止；覆盖完成后使用 `/usr/bin/open -na` 启动桌面新实例。`--no-open` 分支保持不启动。

### Step 2: 验证重复安装与参数行为 [🔵 自动档] [✅ 完成]
- 依赖: Step 1
- 可并行: 否
- 执行者: lead
- 写入范围:
  - .agent/plans/active/2026-0820-fix-macos-installer-relaunch.md
- 关键决策: 使用语法检查、临时 HOME 隔离测试和一次真实桌面覆盖安装，验证脚本可重复执行且启动的是最新二进制。
- 验收:
  - `bash -n install-macos.sh` 通过。
  - 桌面包与 `dist` 可执行文件哈希一致。
- 新进程的可执行路径指向桌面应用。

执行记录：`bash -n`、`git diff --check`、桌面应用签名校验均通过。`--no-open` 覆盖后无 ProfileDeck 进程；默认安装启动 PID 86545；在该实例运行时重复安装，日志明确执行退出与重启，新 PID 为 86671。桌面包与 `dist` SHA-256 均为 `eb8279336dbfa3a70d1c6103cc42dcb46e3926eef93e80f85e6302bfad608d5c`，且无临时目录残留。

### Step 3: 归档并提交 [🔵 自动档] [✅ 完成]
- 依赖: Step 2
- 可并行: 否
- 执行者: lead
- 写入范围:
  - install-macos.sh
  - .agent/plans/done/2026-0820-fix-macos-installer-relaunch.md
- 关键决策: 仅提交安装脚本和本计划，不纳入无关未跟踪旧计划，不 push。
- 验收:
  - `git diff --check` 通过。
- 相关文件完成本地中文提交。

执行记录：已校验最终差异只涉及安装脚本与本计划；计划归档后按 Git 规范创建本地中文提交，不执行 push。

## 关键上下文
- 当前脚本直接删除并复制目标包，但没有先退出旧实例；随后普通 `open` 可能只激活旧进程，因此表现为未覆盖、未启动新版。
- 桌面应用固定安装到 `${HOME}/Desktop/ProfileDeck.app`。
- 覆盖桌面应用属于用户本次明确要求；不修改 `/Applications` 或系统配置。
- `.agent/plans/done/2026-0820-sessiondeck-workspace-design.md` 是无关未跟踪文件，不得纳入提交。

## 已改动文件汇总
- .agent/plans/active/2026-0820-fix-macos-installer-relaunch.md (计划创建)
- install-macos.sh (Step 1)
