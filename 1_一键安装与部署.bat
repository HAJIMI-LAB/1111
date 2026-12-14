@echo off
chcp 65001 >nul
title 架空地图制作环境 - 一键安装与部署
echo 正在启动一键部署脚本（winget 安装软件 + git clone 仓库 + 内嵌 milsymbol.js）...
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\install_env.ps1" -BaseDir "%~dp0."
echo.
pause
