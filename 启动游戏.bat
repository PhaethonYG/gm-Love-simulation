@echo off
chcp 65001 >nul
rem 双击启动《都市物语》（Windows）
cd /d "%~dp0"
where godot >nul 2>nul && (start "" godot --path . & exit /b)
for %%f in (Godot*.exe) do (start "" "%%f" --path . & exit /b)
echo 未找到 Godot。请把 Godot 的 exe 放到本目录，或加入 PATH。
pause
