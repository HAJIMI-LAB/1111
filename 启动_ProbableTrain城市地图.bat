@echo off
chcp 65001 >nul
title ProbableTrain 城市地图生成器 (离线本地服务)
set "TARGET=%~dp0MapGenerator\dist"
if not exist "%TARGET%\index.html" (
    set "TARGET=%~dp0MapGenerator"
)
if not exist "%TARGET%\index.html" (
    echo [提示] 未找到 ProbableTrain MapGenerator 的可运行入口 index.html。
    echo 请先运行 1_一键安装与部署.bat；若仓库仅含源码，请在安装 Node.js 后于 MapGenerator 目录执行：
    echo   npm install ^&^& npx gulp
    pause
    exit /b 1
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\local_server.ps1" -RootDir "%TARGET%" -StartPort 8780 -DefaultFile "index.html" -Title "ProbableTrain City Map Generator (Offline)"
