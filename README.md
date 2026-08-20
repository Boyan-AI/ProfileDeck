# ProfileDeck

ProfileDeck 是面向 macOS 14+ 的多账号浏览器 MVP。项目使用 Swift 6.3、SwiftUI 与 WebKit，工作区数据与旧版 SessionDeck 完全隔离。

每个工作区有独立的稳定 UUID 和 `WKWebsiteDataStore` UUID；同一工作区的多个标签页共享网站数据，不同工作区之间不共享 Cookie。应用状态以版本化 JSON 保存到 `Application Support/ProfileDeck/state.json`，删除记录保留原分组、顺序、标签页和 Data Store UUID，支持恢复。

## 构建

```sh
swift build
swift test
scripts/build-app.sh
```

本地应用会生成在 `dist/ProfileDeck.app`，不会覆盖桌面的旧版应用。

## 一键安装到桌面

在项目根目录执行：

```bash
./install-macos.sh
# 只安装、不自动启动
./install-macos.sh --no-open
```

脚本会构建最新版本并安装到 `~/Desktop/ProfileDeck.app`，只覆盖桌面上同名的 ProfileDeck，不会修改旧版 `SessionDeck.app`。

## 当前能力

- 工作区分组、组内排序、跨组拖动和普通分组排序；“未分组”固定置底。
- 工作区和分组的可恢复删除；恢复时重建原分组和显示顺序，并可确认后永久销毁对应网站数据。
- 标签页新增、关闭、切换、地址导航、搜索、前进、后退和刷新。
- 本地内置新标签页，提供 AnyRouter、GitHub 和 Linux.do 快捷入口。
- 按工作区读取 Cookie，支持搜索、默认掩码、单条删除和清空当前工作区。
- 打开 ProfileDeck 自己的数据目录。

## 边界与限制

首版不包含代理、多出口 IP、浏览器指纹隔离、AnyRouter 专用面板、书签、下载管理、扩展、云同步、许可证或旧版数据迁移。WebKit 网站数据隔离不等同于网络出口或反关联隔离。

`dist/ProfileDeck.app` 是本地 ad-hoc 签名产物，当前构建机输出 arm64；不部署、不发布，也不会替换 `/Users/boyan/Desktop/SessionDeck.app`。
