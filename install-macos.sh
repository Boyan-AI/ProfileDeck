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
INSTALL_TEMP=""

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

# 清理中断安装遗留的临时应用目录，不触碰既有桌面应用。
cleanup_install_temp() {
  if [[ -n "$INSTALL_TEMP" && -d "$INSTALL_TEMP" ]]; then
    rm -rf "$INSTALL_TEMP"
  fi
}

# 先温和退出所有 ProfileDeck 实例，超时后再终止，避免旧进程继续持有已替换的应用包。
stop_running_profiledeck() {
  if ! pgrep -x ProfileDeck >/dev/null 2>&1; then
    return
  fi

  echo "==> 退出正在运行的 ProfileDeck"
  pkill -TERM -x ProfileDeck >/dev/null 2>&1 || true
  for _ in {1..50}; do
    if ! pgrep -x ProfileDeck >/dev/null 2>&1; then
      return
    fi
    sleep 0.1
  done

  echo "警告：ProfileDeck 未及时退出，将强制终止旧进程。" >&2
  pkill -KILL -x ProfileDeck >/dev/null 2>&1 || true
}

trap cleanup_install_temp EXIT

echo "==> 构建 ProfileDeck.app"
"$BUILD_SCRIPT"

if [[ ! -d "$APP_PATH" ]]; then
  echo "错误：未找到构建产物 $APP_PATH" >&2
  exit 1
fi

mkdir -p "$DESKTOP_DIR"
echo "==> 安装到 $DEST_APP"
INSTALL_TEMP="$(mktemp -d "$DESKTOP_DIR/.ProfileDeck-install.XXXXXX")"
STAGED_APP="$INSTALL_TEMP/ProfileDeck.app"
ditto --rsrc --extattr "$APP_PATH" "$STAGED_APP"
codesign --verify --deep --strict "$STAGED_APP"

stop_running_profiledeck

# 目标路径由固定桌面目录和产品名组成，只替换 ProfileDeck，不触碰旧版 SessionDeck。
if [[ -d "$DEST_APP" ]]; then
  rm -rf "$DEST_APP"
fi
mv "$STAGED_APP" "$DEST_APP"

if [[ "$OPEN_AFTER_INSTALL" == true ]]; then
  echo "==> 启动新安装的 ProfileDeck"
  /usr/bin/open -na "$DEST_APP"
fi

echo
echo "安装完成：$DEST_APP"
if [[ "$OPEN_AFTER_INSTALL" == true ]]; then
  echo "应用已启动。"
else
  echo "已跳过启动，可在桌面双击 ProfileDeck.app。"
fi
