#!/usr/bin/env bash
# 在 macOS 上构建 ProfileDeck、覆盖安装到桌面并默认启动。
# 用法：./install-macos.sh；传入 --no-open 可跳过安装后的启动。

set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "错误：此脚本只能在 macOS 上运行。" >&2
  exit 1
fi

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_SCRIPT="$ROOT/scripts/build-app.sh"
APP_PATH="$ROOT/dist/ProfileDeck.app"
DESKTOP_DIR="${HOME}/Desktop"
DEST_APP="$DESKTOP_DIR/ProfileDeck.app"
OPEN_AFTER_INSTALL=true

if [[ "${1:-}" == "--no-open" ]]; then
  OPEN_AFTER_INSTALL=false
elif [[ "${1:-}" == "--open" || -z "${1:-}" ]]; then
  OPEN_AFTER_INSTALL=true
else
  echo "用法：$0 [--no-open|--open]" >&2
  exit 2
fi

if [[ ! -x "$BUILD_SCRIPT" ]]; then
  echo "错误：找不到可执行构建脚本 $BUILD_SCRIPT" >&2
  exit 1
fi

command -v swift >/dev/null 2>&1 || {
  echo "错误：未找到 swift，请安装 Xcode 或 Command Line Tools。" >&2
  exit 1
}
command -v ditto >/dev/null 2>&1 || {
  echo "错误：未找到 macOS ditto 工具。" >&2
  exit 1
}

echo "==> 构建 ProfileDeck.app"
"$BUILD_SCRIPT"

if [[ ! -d "$APP_PATH" ]]; then
  echo "错误：未找到构建产物 $APP_PATH" >&2
  exit 1
fi

mkdir -p "$DESKTOP_DIR"
echo "==> 安装到 $DEST_APP"
# 目标路径由固定桌面目录和产品名组成，只替换 ProfileDeck，不触碰旧版 SessionDeck。
if [[ -d "$DEST_APP" ]]; then
  rm -rf "$DEST_APP"
fi
ditto --rsrc --extattr "$APP_PATH" "$DEST_APP"

if [[ "$OPEN_AFTER_INSTALL" == true ]]; then
  open "$DEST_APP"
fi

echo
echo "安装完成：$DEST_APP"
if [[ "$OPEN_AFTER_INSTALL" == true ]]; then
  echo "应用已启动。"
else
  echo "已跳过启动，可在桌面双击 ProfileDeck.app。"
fi
