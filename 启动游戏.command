#!/bin/bash
# 双击启动《都市物语》（macOS）
cd "$(dirname "$0")"
for g in "$(command -v godot)" /opt/homebrew/bin/godot /usr/local/bin/godot \
         /Applications/Godot.app/Contents/MacOS/Godot "$HOME/Applications/Godot.app/Contents/MacOS/Godot"; do
  if [ -n "$g" ] && [ -x "$g" ]; then
    "$g" --path . >/dev/null 2>&1 &
    disown
    osascript -e 'tell application "Terminal" to close (every window whose name contains "启动游戏")' >/dev/null 2>&1 &
    exit 0
  fi
done
echo "未找到 Godot。请先安装：brew install --cask godot"
read -n 1 -s -r -p "按任意键关闭……"
