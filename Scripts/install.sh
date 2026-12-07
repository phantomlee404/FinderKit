#!/bin/bash
# Explicit user-invoked installation; never changes the Finder extension switch.
set -euo pipefail
cd "$(dirname "$0")/.."
app="$PWD/build/FinderKit.app"
if [[ ! -d "$app" ]]; then echo '请先执行 ./Scripts/build.sh' >&2; exit 1; fi
codesign --verify --deep --strict "$app"
destination="${1:-$HOME/Applications}"
mkdir -p "$destination"
destination="$(cd "$destination" && pwd)"
case "$destination" in
    "$PWD/build"|"$PWD/build/"*) echo '安装目录不能在 build 目录内。' >&2; exit 1 ;;
esac
# Stage on the same volume before replacing an existing installation.
staging="$(mktemp -d "$destination/.finderkit-install.XXXXXX")"
trap 'rm -rf "$staging"' EXIT
ditto "$app" "$staging/FinderKit.app"
if [[ -e "$destination/FinderKit.app" ]]; then
    backup="$destination/FinderKit.backup.$(date +%Y%m%d-%H%M%S).app"
    mv "$destination/FinderKit.app" "$backup"
    echo "旧版本已备份：${backup}（回滚时移回 FinderKit.app）"
fi
mv "$staging/FinderKit.app" "$destination/FinderKit.app"
open "$destination/FinderKit.app"
echo "已安装：$destination/FinderKit.app"
echo '请在应用中点“去启用”，手动打开 FinderKit 的 Finder 扩展开关。'
