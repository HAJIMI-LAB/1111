@echo off
chcp 65001 >nul
title Azgaar 架空世界地图生成器 (离线本地服务)
set "TARGET=%~dp0Fantasy-Map-Generator"
if not exist "%TARGET%\index.html" (
    echo [提示] 未找到 "%TARGET%\index.html"
    echo 请先双击运行 1_一键安装与部署.bat 完成仓库克隆。
    pause
    exit /b 1
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\local_server.ps1" -RootDir "%TARGET%" -StartPort 8765 -DefaultFile "index.html" -Title "Azgaar Fantasy Map Generator (Offline)"
