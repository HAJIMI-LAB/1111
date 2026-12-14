@echo off
chcp 65001 >nul
title 将 mapnovel 关联软件与环境迁移至 D:\Apps
echo ============================================================
echo   将 Inkscape / GIMP 3 / Python 迁移至 D:\Apps
echo   并从本地缓存安装 QGIS 到 D:\Apps\QGIS_LTR
echo   注意：迁移 C:\Program Files\Inkscape 需要管理员权限。
echo ============================================================
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\migrate_to_d.ps1" -InstallQgis
echo.
pause
