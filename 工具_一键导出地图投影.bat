@echo off
setlocal
chcp 65001 >nul
set "PYTHONUTF8=1"
title 离线地图投影导出
if exist "%~dp0.venv\Scripts\python.exe" (
    "%~dp0.venv\Scripts\python.exe" "%~dp0scripts\project_world.py" %*
) else (
    where py >nul 2>nul
    if errorlevel 1 (
        python "%~dp0scripts\project_world.py" %*
    ) else (
        py -3 "%~dp0scripts\project_world.py" %*
    )
)
set "RC=%ERRORLEVEL%"
if not "%RC%"=="0" echo 请查看上面的错误信息。
if not defined MAPNOVEL_NO_PAUSE pause
exit /b %RC%
