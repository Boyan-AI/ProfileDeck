#!/bin/zsh
set -euo pipefail

project_root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$project_root"
export CLANG_MODULE_CACHE_PATH="$project_root/.build/module-cache"
export SWIFT_MODULECACHE_PATH="$project_root/.build/module-cache"
swift build -c release --product ProfileDeck
mkdir -p dist/ProfileDeck.app/Contents/MacOS dist/ProfileDeck.app/Contents/Resources
cp .build/release/ProfileDeck dist/ProfileDeck.app/Contents/MacOS/ProfileDeck
cp Resources/Info.plist dist/ProfileDeck.app/Contents/Info.plist
codesign --force --deep --sign - dist/ProfileDeck.app
echo "已生成 dist/ProfileDeck.app"
