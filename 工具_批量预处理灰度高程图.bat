@echo off
chcp 65001 >nul
title 灰度高程图（Heightmap）批量预处理工具
echo ============================================================
echo   AI 灰度高程图批量预处理（适配 Azgaar's 与 QGIS）
echo   用法 1：将图片放到 heightmaps_input 文件夹后直接双击本脚本
echo   用法 2：直接把单张图片或文件夹拖拽到本 .bat 图标上
echo ============================================================
echo.

set "PY_CMD="
set "PY_ARGS="
if exist "%~dp0.venv\Scripts\python.exe" set "PY_CMD=%~dp0.venv\Scripts\python.exe"
if not defined PY_CMD (
    where py >nul 2>nul && (
        set "PY_CMD=py"
        set "PY_ARGS=-3"
    )
)
if not defined PY_CMD (
    where python >nul 2>nul && set "PY_CMD=python"
)

if not defined PY_CMD (
    echo [错误] 未检测到 Python。请先运行 1_一键安装与部署.bat 或执行：
    echo        winget install Python.Python.3.12
    pause
    exit /b 1
)

set /p SEA="请输入海洋压黑阈值 0-255（直接回车默认 38）："
if "%SEA%"=="" set "SEA=38"
set /p BLUR="请输入高斯平滑强度 sigma（直接回车默认 1.2，填 0 关闭）："
if "%BLUR%"=="" set "BLUR=1.2"

echo.
if "%~1"=="" (
    "%PY_CMD%" %PY_ARGS% "%~dp0scripts\preprocess_heightmap.py" --sea-level %SEA% --blur %BLUR%
) else (
    "%PY_CMD%" %PY_ARGS% "%~dp0scripts\preprocess_heightmap.py" --sea-level %SEA% --blur %BLUR% %*
)

echo.
pause
